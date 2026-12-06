import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import '../catalog/widgets.dart';
import '../home/auth_action.dart';
import 'orders_data.dart';
import 'orders_widgets.dart';

/// Вкладка «Заявки»: мои заявки (клиент) и лента открытых заявок (мастер).
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final loggedIn = ref.watch(loggedInProvider).valueOrNull ?? false;

    if (!loggedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tabOrders), actions: const [AuthAction(), SizedBox(width: 4)]),
        body: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: l10n.loginRequired,
          subtitle: l10n.tapToHire,
          action: SizedBox(
            width: 220,
            child: FilledButton(onPressed: () => context.push('/login'), child: Text(l10n.loginAction)),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tabOrders),
          actions: const [AuthAction(), SizedBox(width: 4)],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(Radii.md + 4),
                ),
                child: TabBar(
                  splashBorderRadius: BorderRadius.circular(Radii.md),
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: [Tab(height: 44, text: l10n.myOrders), Tab(height: 44, text: l10n.orderFeed)],
                ),
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final created = await context.push<bool>('/orders/new');
            if (created == true) ref.invalidate(myOrdersProvider);
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.newOrder),
        ),
        body: const TabBarView(children: [
          _OrderList(feed: false),
          _OrderList(feed: true),
        ]),
      ),
    );
  }
}

class _OrderList extends ConsumerWidget {
  const _OrderList({required this.feed});
  final bool feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = feed ? feedProvider : myOrdersProvider;
    final data = ref.watch(provider);
    return data.when(
      loading: () => const Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 0), child: SkeletonList(count: 4)),
      error: (e, _) {
        // Лента для не-мастера: 403 — это не сбой, а объяснение
        if (feed && e is DioException && e.response?.statusCode == 403) {
          return EmptyState(icon: Icons.verified_user_outlined, title: l10n.feedForSpecialists);
        }
        return ErrorRetry(onRetry: () => ref.invalidate(provider));
      },
      data: (orders) => orders.isEmpty
          ? EmptyState(
              icon: feed ? Icons.inbox_outlined : Icons.assignment_outlined,
              title: l10n.noOrders,
              subtitle: feed ? null : l10n.tapToHire,
            )
          : RefreshIndicator(
              onRefresh: () async => ref.invalidate(provider),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: orders.length,
                itemBuilder: (_, i) => FadeSlideIn(
                  key: ValueKey(orders[i].id),
                  index: i,
                  child: OrderCard(
                    order: orders[i],
                    onTap: () async {
                      await context.push('/orders/${orders[i].id}');
                      ref.invalidate(provider);
                    },
                  ),
                ),
              ),
            ),
    );
  }
}
