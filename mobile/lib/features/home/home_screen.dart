import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import '../catalog/catalog_screen.dart';
import '../orders/orders_screen.dart';
import 'auth_action.dart';

/// Главный экран с нижней навигацией. Вкладки плавно сменяют друг друга и сохраняют состояние.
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
    final tabs = <({String label, IconData icon, IconData selected})>[
      (label: l10n.tabMasters, icon: Icons.handyman_outlined, selected: Icons.handyman_rounded),
      (label: l10n.tabOrders, icon: Icons.assignment_outlined, selected: Icons.assignment_rounded),
      (label: l10n.tabShop, icon: Icons.storefront_outlined, selected: Icons.storefront_rounded),
      (label: l10n.tabChats, icon: Icons.chat_bubble_outline_rounded, selected: Icons.chat_bubble_rounded),
      (label: l10n.tabProfile, icon: Icons.person_outline_rounded, selected: Icons.person_rounded),
    ];

    final pages = <Widget>[
      const CatalogScreen(),
      const OrdersScreen(),
      for (var i = 2; i < tabs.length; i++) _ComingSoon(icon: tabs[i].selected, title: tabs[i].label),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < pages.length; i++)
            // Неактивные вкладки не перерисовываются, активная плавно проявляется
            _TabFade(active: i == _index, child: pages[i]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        animationDuration: Motion.normal,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
        ],
      ),
    );
  }
}

class _TabFade extends StatelessWidget {
  const _TabFade({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => TickerMode(
        enabled: active,
        child: AnimatedOpacity(
          opacity: active ? 1 : 0,
          duration: reduceMotion(context) ? Duration.zero : Motion.normal,
          curve: Motion.enter,
          child: child,
        ),
      );
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [AuthAction(), SizedBox(width: 4)]),
      body: EmptyState(icon: icon, title: title, subtitle: l10n.comingSoon),
    );
  }
}
