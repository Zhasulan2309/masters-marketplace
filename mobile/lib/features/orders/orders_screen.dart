import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../catalog/widgets.dart';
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
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l10n.loginRequired),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => context.push('/login'), child: Text(l10n.loginAction)),
        ]),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: TabBar(tabs: [Tab(text: l10n.myOrders), Tab(text: l10n.orderFeed)]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final created = await context.push<bool>('/orders/new');
            if (created == true) ref.invalidate(myOrdersProvider);
          },
          icon: const Icon(Icons.add),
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
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) {
        // Лента для не-мастера: 403 — это не сбой, а объяснение
        if (feed && e is DioException && e.response?.statusCode == 403) {
          return Center(
              child: Padding(padding: const EdgeInsets.all(24), child: Text(l10n.feedForSpecialists, textAlign: TextAlign.center)));
        }
        return ErrorRetry(onRetry: () => ref.invalidate(provider));
      },
      data: (orders) => orders.isEmpty
          ? Center(child: Text(l10n.noOrders))
          : RefreshIndicator(
              onRefresh: () async => ref.invalidate(provider),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: orders.length,
                itemBuilder: (_, i) => OrderCard(
                  order: orders[i],
                  onTap: () async {
                    await context.push('/orders/${orders[i].id}');
                    ref.invalidate(provider);
                  },
                ),
              ),
            ),
    );
  }
}
