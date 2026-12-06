import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../catalog/catalog_screen.dart';

/// Каркас главного экрана: нижняя навигация. Содержимое вкладок наполняем по этапам плана.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          IconButton(
            tooltip: l10n.loginAction,
            icon: const Icon(Icons.login),
            onPressed: () => context.push('/login'),
          ),
        ],
      ),
      body: _index == 0 ? const CatalogScreen() : Center(child: Text(l10n.comingSoon)),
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
