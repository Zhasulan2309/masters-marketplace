import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import '../../l10n/gen/app_localizations.dart';
import '../orders/orders_data.dart';

/// Вход по номеру телефона и SMS-коду (POST /auth/otp/request и /auth/otp/verify).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController(text: '+7');
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DioException catch (e) {
      final data = e.response?.data;
      setState(() => _error = data is Map ? data['message']?.toString() : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
        await ref.read(dioProvider).post('/auth/otp/request', data: {'phone': _phone.text.trim()});
        setState(() => _codeSent = true);
      });

  Future<void> _verify() => _run(() async {
        final r = await ref.read(dioProvider).post('/auth/otp/verify', data: {
          'phone': _phone.text.trim(),
          'code': _code.text.trim(),
          // для нового пользователя понадобится имя, добавим отдельным шагом
          'fullName': 'Новый пользователь',
        });
        await ref
            .read(tokenStorageProvider)
            .save(r.data['accessToken'] as String, r.data['refreshToken'] as String);
        ref.invalidate(loggedInProvider);
        ref.invalidate(meProvider);
        ref.invalidate(myOrdersProvider);
        ref.invalidate(feedProvider);
        if (mounted) context.go('/');
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              enabled: !_codeSent,
              decoration: InputDecoration(labelText: l10n.phoneLabel),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.codeLabel),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : (_codeSent ? _verify : _sendCode),
              child: Text(_codeSent ? l10n.signIn : l10n.sendCode),
            ),
          ],
        ),
      ),
    );
  }
}
