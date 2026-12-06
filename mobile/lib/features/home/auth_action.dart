import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/token_storage.dart';
import '../../l10n/gen/app_localizations.dart';
import '../orders/orders_data.dart';

/// Кнопка входа или выхода. Размер 48x48, чтобы попадать пальцем.
class AuthAction extends ConsumerWidget {
  const AuthAction({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final loggedIn = ref.watch(loggedInProvider).valueOrNull ?? false;
    final color = onDark ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return IconButton(
      tooltip: loggedIn ? l10n.logout : l10n.loginAction,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: onDark ? Colors.white.withValues(alpha: 0.16) : null,
      ),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Icon(loggedIn ? Icons.logout_rounded : Icons.login_rounded, key: ValueKey(loggedIn), color: color),
      ),
      onPressed: () async {
        if (!loggedIn) {
          context.push('/login');
          return;
        }
        await ref.read(tokenStorageProvider).clear();
        ref.invalidate(loggedInProvider);
        ref.invalidate(myOrdersProvider);
        ref.invalidate(feedProvider);
        ref.invalidate(meProvider);
      },
    );
  }
}
