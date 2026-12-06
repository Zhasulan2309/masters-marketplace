import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/token_storage.dart';
import '../../core/ui.dart';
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
      HapticFeedback.heavyImpact();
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
    final p = context.palette;

    return Scaffold(
      backgroundColor: context.scheme.surface,
      body: Column(children: [
        // Верхняя часть: бренд на градиенте
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [p.heroStart, p.heroEnd], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.xl + 8)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 24, 36),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconButton(
                  style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => context.canPop() ? context.pop() : context.go('/'),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: FadeSlideIn(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.handyman_rounded, color: Colors.white, size: 34),
                      ),
                      const SizedBox(height: 20),
                      Text(l10n.welcomeTitle,
                          style: context.text.headlineMedium?.copyWith(color: Colors.white)),
                      const SizedBox(height: 6),
                      Text(l10n.loginSubtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.35)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: AnimatedSwitcher(
              duration: Motion.normal,
              switchInCurve: Motion.enter,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: _codeSent ? _codeStep(context, l10n) : _phoneStep(context, l10n),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _phoneStep(BuildContext context, AppLocalizations l10n) => Column(
        key: const ValueKey('phone'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofocus: true,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.5),
            decoration: InputDecoration(labelText: l10n.phoneLabel, prefixIcon: const Icon(Icons.phone_rounded)),
            onSubmitted: (_) => _busy ? null : _sendCode(),
          ),
          _error_(context),
          const SizedBox(height: 20),
          _submit(l10n.sendCode, _sendCode),
        ],
      );

  Widget _codeStep(BuildContext context, AppLocalizations l10n) => Column(
        key: const ValueKey('code'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.codeSentTo(_phone.text.trim()), style: TextStyle(color: context.palette.muted)),
          const SizedBox(height: 14),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofocus: true,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 12),
            decoration: InputDecoration(labelText: l10n.codeLabel, counterText: ''),
            onSubmitted: (_) => _busy ? null : _verify(),
          ),
          _error_(context),
          const SizedBox(height: 20),
          _submit(l10n.signIn, _verify),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _codeSent = false;
                      _code.clear();
                      _error = null;
                    }),
            child: Text(l10n.changeNumber),
          ),
        ],
      );

  Widget _error_(BuildContext context) => AnimatedSize(
        duration: Motion.normal,
        curve: Motion.enter,
        child: _error == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: context.palette.danger),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: TextStyle(color: context.palette.danger))),
                ]),
              ),
      );

  Widget _submit(String label, VoidCallback onTap) => FilledButton(
        onPressed: _busy ? null : onTap,
        child: AnimatedSwitcher(
          duration: Motion.fast,
          child: _busy
              ? const SizedBox(
                  key: ValueKey('busy'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Text(label, key: const ValueKey('label')),
        ),
      );
}
