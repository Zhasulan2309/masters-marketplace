import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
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
        loading: () => const Padding(padding: EdgeInsets.all(20), child: SkeletonList(count: 3)),
        error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(orderProvider(id))),
        data: (o) => me.when(
          loading: () => const Padding(padding: EdgeInsets.all(20), child: SkeletonList(count: 3)),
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
    final p = context.palette;
    final o = order;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        FadeSlideIn(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(o.title, style: context.text.headlineMedium?.copyWith(fontSize: 26, height: 1.15))),
            const SizedBox(width: 10),
            StatusBadge(statusLabel(l10n, o.status), o.status),
          ]),
        ),
        const SizedBox(height: 6),
        FadeSlideIn(
          index: 1,
          child: Text('${o.categoryName} · ${o.cityName}', style: TextStyle(color: p.muted)),
        ),
        if (o.status != 'CANCELLED') ...[
          const SizedBox(height: 20),
          FadeSlideIn(index: 2, child: StatusStepper(status: o.status)),
        ],
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 3,
          child: _InfoCard(order: o),
        ),
        const SizedBox(height: 24),
        if (isOwner)
          ..._ownerSection(context, ref, l10n)
        else
          ..._specialistSection(context, ref, l10n),
      ],
    );
  }

  // ---------------------------------------------------------------- клиент

  List<Widget> _ownerSection(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final bids = ref.watch(orderBidsProvider(order.id));
    return [
      Row(children: [
        Text(l10n.bidsTitle, style: context.text.titleLarge),
        const SizedBox(width: 8),
        if (bids.valueOrNull != null) Pill('${bids.value!.length}', fg: context.scheme.primary, bg: context.scheme.primaryContainer),
      ]),
      const SizedBox(height: 12),
      bids.when(
        loading: () => const SkeletonList(count: 2),
        error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(orderBidsProvider(order.id))),
        data: (list) {
          if (list.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: context.palette.surfaceAlt, borderRadius: BorderRadius.circular(Radii.lg)),
              child: Row(children: [
                Icon(Icons.hourglass_top_rounded, color: context.palette.muted),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.noBids, style: TextStyle(color: context.palette.muted))),
              ]),
            );
          }
          final pending = list.where((b) => b.status == 'PENDING').toList();
          final bestId = pending.length > 1 ? (pending.toList()..sort((a, b) => a.price.compareTo(b.price))).first.id : null;
          return Column(children: [
            for (var i = 0; i < list.length; i++)
              FadeSlideIn(
                key: ValueKey(list[i].id),
                index: i,
                child: _BidCard(
                  bid: list[i],
                  best: list[i].id == bestId,
                  canAccept: order.status == 'OPEN' && list[i].status == 'PENDING',
                  onAccept: () => _run(context, () async {
                    HapticFeedback.mediumImpact();
                    await ref.read(ordersRepositoryProvider).accept(list[i].id);
                    _refresh(ref);
                  }),
                ),
              ),
          ]);
        },
      ),
      if (order.status == 'OPEN' || order.status == 'ASSIGNED') ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: context.palette.danger),
          icon: const Icon(Icons.close_rounded),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(l10n.confirmCancel),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.no)),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: context.palette.danger),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.yes),
                  ),
                ],
              ),
            );
            if (ok != true || !context.mounted) return;
            await _run(context, () async {
              await ref.read(ordersRepositoryProvider).cancel(order.id);
              _refresh(ref);
            });
          },
          label: Text(l10n.cancelOrder),
        ),
      ],
    ];
  }

  // ---------------------------------------------------------------- мастер

  List<Widget> _specialistSection(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final bid = order.myBid;
    if (bid != null) {
      return [
        Text(l10n.yourBid, style: context.text.titleLarge),
        const SizedBox(height: 12),
        _BidCard(bid: bid, best: false, canAccept: false, onAccept: () {}),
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
      Text(l10n.yourBid, style: context.text.titleLarge),
      const SizedBox(height: 12),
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final o = order;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: p.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (o.description != null) ...[
          Text(o.description!, style: context.text.bodyLarge?.copyWith(height: 1.45)),
          const Divider(height: 28),
        ],
        _row(context, Icons.place_rounded, l10n.addressLabel,
            o.street == null ? l10n.orderAddressHidden : [o.street, o.addressDetails].whereType<String>().join(', '),
            muted: o.street == null),
        if (o.budgetText != null) ...[
          const SizedBox(height: 14),
          _row(context, Icons.payments_rounded, l10n.orderSectionBudget, '${o.budgetText} тг'),
        ],
        if (o.finalPrice != null) ...[
          const SizedBox(height: 14),
          _row(context, Icons.check_circle_rounded, l10n.chosenMaster, l10n.bidPrice(o.finalPrice.toString()),
              highlight: true),
        ],
      ]),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value,
      {bool muted = false, bool highlight = false}) {
    final p = context.palette;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: highlight ? p.successSoft : context.scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: highlight ? p.success : context.scheme.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: p.muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: muted ? p.muted : context.scheme.onSurface,
                fontSize: highlight ? 17 : 15,
              )),
        ]),
      ),
    ]);
  }
}

class _BidCard extends StatelessWidget {
  const _BidCard({required this.bid, required this.best, required this.canAccept, required this.onAccept});
  final Bid bid;
  final bool best;
  final bool canAccept;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final accepted = bid.status == 'ACCEPTED';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accepted ? p.successSoft.withValues(alpha: 0.5) : context.scheme.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: accepted ? p.success : (best ? context.scheme.primary : p.border), width: accepted || best ? 1.6 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GradientAvatar(bid.specialistName, radius: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(
                onTap: () => context.push('/specialists/${bid.specialistId}'),
                child: Text(bid.specialistName, style: context.text.titleMedium),
              ),
              const SizedBox(height: 2),
              RatingPill(rating: bid.ratingAvg, count: bid.ratingCount),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(l10n.bidPrice(bid.price.toString()),
                style: context.text.titleLarge?.copyWith(color: context.scheme.primary)),
            if (bid.estimatedHours != null)
              Text(l10n.hoursShort(bid.estimatedHours!.toStringAsFixed(bid.estimatedHours! % 1 == 0 ? 0 : 1)),
                  style: TextStyle(color: p.muted, fontSize: 12)),
          ]),
        ]),
        if (bid.message != null) ...[
          const SizedBox(height: 12),
          Text(bid.message!, style: context.text.bodyMedium?.copyWith(height: 1.4)),
        ],
        const SizedBox(height: 14),
        Row(children: [
          StatusBadge(bidStatusLabel(l10n, bid.status), bid.status),
          if (best) ...[
            const SizedBox(width: 8),
            Pill(l10n.bestPrice, icon: Icons.local_offer_rounded, fg: p.accentText, bg: p.warningSoft),
          ],
          const Spacer(),
          if (canAccept)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 44), padding: const EdgeInsets.symmetric(horizontal: 20)),
              onPressed: onAccept,
              child: Text(l10n.acceptBid),
            ),
        ]),
      ]),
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
      HapticFeedback.mediumImpact();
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
        AnimatedSize(
          duration: Motion.normal,
          child: _error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: TextStyle(color: context.palette.danger)),
                ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _send,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_rounded),
          label: Text(l10n.sendBid),
        ),
      ]),
    );
  }
}
