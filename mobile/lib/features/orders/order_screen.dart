import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../catalog/widgets.dart';
import 'orders_data.dart';
import 'orders_widgets.dart';

/// Заявка: клиент видит отклики и выбирает мастера, мастер оставляет или отзывает свой отклик.
class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(id));
    final me = ref.watch(meProvider);

    return Scaffold(
      appBar: AppBar(),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(orderProvider(id))),
        data: (o) => me.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(meProvider)),
          data: (m) => _Body(order: o, isOwner: o.clientId == m.id),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.order, required this.isOwner});
  final Order order;
  final bool isOwner;

  void _refresh(WidgetRef ref) {
    ref.invalidate(orderProvider(order.id));
    ref.invalidate(orderBidsProvider(order.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final o = order;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(children: [
          Expanded(child: Text(o.title, style: theme.textTheme.titleLarge)),
          StatusBadge(statusLabel(l10n, o.status), statusColor(o.status)),
        ]),
        const SizedBox(height: 6),
        Text('${o.categoryName} · ${o.cityName}', style: theme.textTheme.bodyMedium),
        if (o.budgetText != null) ...[
          const SizedBox(height: 6),
          Text(l10n.budgetRange(o.budgetText!), style: theme.textTheme.bodyMedium),
        ],
        if (o.description != null) ...[
          const SizedBox(height: 16),
          Text(o.description!, style: theme.textTheme.bodyLarge),
        ],
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(o.street == null ? l10n.orderAddressHidden : [o.street, o.addressDetails].whereType<String>().join(', ')),
            subtitle: Text(l10n.addressLabel),
          ),
        ),
        if (o.finalPrice != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.bidPrice(o.finalPrice.toString()),
                style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
          ),
        const SizedBox(height: 20),
        if (isOwner) ..._ownerSection(context, ref, l10n, theme) else ..._specialistSection(context, ref, l10n, theme),
      ],
    );
  }

  // ---------------------------------------------------------------- клиент

  List<Widget> _ownerSection(BuildContext context, WidgetRef ref, AppLocalizations l10n, ThemeData theme) {
    final bids = ref.watch(orderBidsProvider(order.id));
    return [
      Text(l10n.bidsTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      bids.when(
        loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(orderBidsProvider(order.id))),
        data: (list) => list.isEmpty
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(l10n.noBids))
            : Column(children: [
                for (final b in list)
                  _BidCard(
                    bid: b,
                    canAccept: order.status == 'OPEN' && b.status == 'PENDING',
                    onAccept: () => _run(context, () async {
                      await ref.read(ordersRepositoryProvider).accept(b.id);
                      _refresh(ref);
                    }),
                  ),
              ]),
      ),
      if (order.status == 'OPEN' || order.status == 'ASSIGNED') ...[
        const SizedBox(height: 16),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(l10n.confirmCancel),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.no)),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.yes)),
                ],
              ),
            );
            if (ok != true || !context.mounted) return;
            await _run(context, () async {
              await ref.read(ordersRepositoryProvider).cancel(order.id);
              _refresh(ref);
            });
          },
          child: Text(l10n.cancelOrder),
        ),
      ],
    ];
  }

  // ---------------------------------------------------------------- мастер

  List<Widget> _specialistSection(BuildContext context, WidgetRef ref, AppLocalizations l10n, ThemeData theme) {
    final bid = order.myBid;
    if (bid != null) {
      return [
        Text(l10n.yourBid, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _BidCard(bid: bid, canAccept: false, onAccept: () {}),
        if (bid.status == 'PENDING')
          OutlinedButton(
            onPressed: () => _run(context, () async {
              await ref.read(ordersRepositoryProvider).withdraw(bid.id);
              _refresh(ref);
            }),
            child: Text(l10n.withdrawBid),
          ),
      ];
    }
    if (order.status != 'OPEN') return const [];
    return [
      Text(l10n.yourBid, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      _BidForm(orderId: order.id, onSent: () => _refresh(ref)),
    ];
  }

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    }
  }
}

class _BidCard extends StatelessWidget {
  const _BidCard({required this.bid, required this.canAccept, required this.onAccept});
  final Bid bid;
  final bool canAccept;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            InitialsAvatar(bid.specialistName, radius: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                InkWell(
                  onTap: () => context.push('/specialists/${bid.specialistId}'),
                  child: Text(bid.specialistName, style: theme.textTheme.titleSmall),
                ),
                if (bid.ratingAvg != null)
                  Row(children: [
                    const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF5A623)),
                    Text(' ${bid.ratingAvg!.toStringAsFixed(1)} · ${l10n.reviewsCount(bid.ratingCount)}',
                        style: theme.textTheme.bodySmall),
                  ])
                else
                  Text(l10n.noRatingYet, style: theme.textTheme.bodySmall),
              ]),
            ),
            Text(l10n.bidPrice(bid.price.toString()),
                style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
          ]),
          if (bid.estimatedHours != null) ...[
            const SizedBox(height: 8),
            Text('${l10n.hoursLabel}: ${bid.estimatedHours!.toStringAsFixed(bid.estimatedHours! % 1 == 0 ? 0 : 1)}',
                style: theme.textTheme.bodySmall),
          ],
          if (bid.message != null) ...[
            const SizedBox(height: 8),
            Text(bid.message!),
          ],
          const SizedBox(height: 10),
          Row(children: [
            StatusBadge(bidStatusLabel(l10n, bid.status), statusColor(bid.status)),
            const Spacer(),
            if (canAccept) FilledButton(onPressed: onAccept, child: Text(l10n.acceptBid)),
          ]),
        ]),
      ),
    );
  }
}

class _BidForm extends ConsumerStatefulWidget {
  const _BidForm({required this.orderId, required this.onSent});
  final String orderId;
  final VoidCallback onSent;

  @override
  ConsumerState<_BidForm> createState() => _BidFormState();
}

class _BidFormState extends ConsumerState<_BidForm> {
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _hours = TextEditingController();
  final _message = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    _hours.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(ordersRepositoryProvider).placeBid(
            widget.orderId,
            int.parse(_price.text.trim()),
            double.tryParse(_hours.text.trim().replaceAll(',', '.')),
            _message.text.trim().isEmpty ? null : _message.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).bidSent)));
      widget.onSent();
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.priceLabel),
              validator: (v) => int.tryParse((v ?? '').trim()) == null ? l10n.requiredField : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _hours,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.hoursLabel),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        TextFormField(
          controller: _message,
          maxLines: 3,
          decoration: InputDecoration(labelText: l10n.messageLabel),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _send, child: Text(l10n.sendBid)),
      ]),
    );
  }
}
