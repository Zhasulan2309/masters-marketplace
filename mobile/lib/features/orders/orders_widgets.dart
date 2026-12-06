import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import 'orders_data.dart';

String statusLabel(AppLocalizations l10n, String status) => switch (status) {
      'OPEN' => l10n.statusOPEN,
      'ASSIGNED' => l10n.statusASSIGNED,
      'IN_PROGRESS' => l10n.statusIN_PROGRESS,
      'COMPLETED' => l10n.statusCOMPLETED,
      'CANCELLED' => l10n.statusCANCELLED,
      'DISPUTED' => l10n.statusDISPUTED,
      _ => status,
    };

String bidStatusLabel(AppLocalizations l10n, String status) => switch (status) {
      'PENDING' => l10n.bidPENDING,
      'ACCEPTED' => l10n.bidACCEPTED,
      'REJECTED' => l10n.bidREJECTED,
      'WITHDRAWN' => l10n.bidWITHDRAWN,
      _ => status,
    };

/// Цвет текста и фона плашки для статуса заявки или отклика.
({Color fg, Color bg}) statusColors(BuildContext context, String status) {
  final p = context.palette;
  return switch (status) {
    'OPEN' => (fg: p.info, bg: p.infoSoft),
    'ASSIGNED' || 'ACCEPTED' || 'COMPLETED' => (fg: p.success, bg: p.successSoft),
    'PENDING' || 'IN_PROGRESS' => (fg: p.warning, bg: p.warningSoft),
    'DISPUTED' => (fg: p.danger, bg: p.dangerSoft),
    _ => (fg: p.muted, bg: p.surfaceAlt),
  };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, this.status, {super.key});
  final String label;
  final String status;

  @override
  Widget build(BuildContext context) {
    final c = statusColors(context, status);
    return AnimatedSwitcher(
      duration: Motion.normal,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(anim), child: child),
      ),
      child: Pill(label, key: ValueKey(status), fg: c.fg, bg: c.bg),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap});
  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final accent = statusColors(context, order.status).fg;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.scheme.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: p.border),
        ),
        child: Pressable(
          onTap: onTap,
          haptic: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.lg),
            child: IntrinsicHeight(
              child: Row(children: [
                Container(width: 5, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: Text(order.title,
                              maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.titleMedium),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(statusLabel(l10n, order.status), order.status),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.place_outlined, size: 15, color: p.muted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('${order.categoryName} · ${order.cityName}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted, fontSize: 13)),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        if (order.budgetText != null)
                          Text(l10n.budgetRange(order.budgetText!),
                              style: TextStyle(fontWeight: FontWeight.w700, color: context.scheme.onSurface)),
                        const Spacer(),
                        if (order.myBid != null)
                          StatusBadge(bidStatusLabel(l10n, order.myBid!.status), order.myBid!.status)
                        else
                          Row(children: [
                            Icon(Icons.forum_outlined, size: 16, color: p.muted),
                            const SizedBox(width: 4),
                            Text(l10n.bidsCount(order.bidsCount), style: TextStyle(color: p.muted, fontSize: 13)),
                          ]),
                      ]),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Шаги жизни заявки. Пройденные шаги закрашены, текущий слегка «пульсирует».
class StatusStepper extends StatelessWidget {
  const StatusStepper({super.key, required this.status});
  final String status;

  static const _order = ['OPEN', 'ASSIGNED', 'IN_PROGRESS', 'COMPLETED'];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final scheme = context.scheme;
    final labels = [l10n.stepOpen, l10n.stepChosen, l10n.stepWork, l10n.stepDone];
    final current = _order.indexOf(status);
    final cancelled = current < 0;

    return Row(children: [
      for (var i = 0; i < _order.length; i++) ...[
        Expanded(
          child: Column(children: [
            AnimatedContainer(
              duration: Motion.slow,
              curve: Motion.enter,
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: !cancelled && i <= current ? scheme.primary : scheme.surface,
                border: Border.all(
                    color: !cancelled && i <= current ? scheme.primary : p.border, width: 2),
              ),
              child: AnimatedSwitcher(
                duration: Motion.normal,
                child: !cancelled && i < current
                    ? Icon(Icons.check_rounded, key: const ValueKey('done'), size: 18, color: scheme.onPrimary)
                    : Text('${i + 1}',
                        key: ValueKey('n$i$current'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: !cancelled && i == current ? scheme.onPrimary : p.muted,
                        )),
              ),
            ),
            const SizedBox(height: 6),
            Text(labels[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: !cancelled && i == current ? FontWeight.w700 : FontWeight.w500,
                  color: !cancelled && i <= current ? scheme.onSurface : p.muted,
                )),
          ]),
        ),
        if (i < _order.length - 1)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: AnimatedContainer(
                duration: Motion.slow,
                height: 3,
                decoration: BoxDecoration(
                  color: !cancelled && i < current ? scheme.primary : p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
      ],
    ]);
  }
}
