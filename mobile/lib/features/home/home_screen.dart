import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/token_storage.dart';

import '../../l10n/gen/app_localizations.dart';
import '../catalog/catalog_screen.dart';
import '../orders/orders_data.dart';
import '../orders/orders_screen.dart';

/// Каркас главного экрана: нижняя навигация. Содержимое вкладок наполняем по этапам плана.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loggedIn = ref.watch(loggedInProvider).valueOrNull ?? false;
    final tabs = <({String label, IconData icon})>[
      (label: l10n.tabMasters, icon: Icons.handyman_outlined),
      (label: l10n.tabOrders, icon: Icons.assignment_outlined),
      (label: l10n.tabShop, icon: Icons.storefront_outlined),
      (label: l10n.tabChats, icon: Icons.chat_bubble_outline),
      (label: l10n.tabProfile, icon: Icons.person_outline),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[_index].label),
        actions: [
          if (loggedIn)
            IconButton(
              tooltip: l10n.logout,
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await ref.read(tokenStorageProvider).clear();
                ref.invalidate(loggedInProvider);
                ref.invalidate(myOrdersProvider);
                ref.invalidate(feedProvider);
                ref.invalidate(meProvider);
              },
            )
          else
            IconButton(
              tooltip: l10n.loginAction,
              icon: const Icon(Icons.login),
              onPressed: () => context.push('/login'),
            ),
        ],
      ),
      body: switch (_index) {
        0 => const CatalogScreen(),
        1 => const OrdersScreen(),
        _ => Center(child: Text(l10n.comingSoon)),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs) NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}
