import 'package:flutter/material.dart';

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

Color statusColor(String status) => switch (status) {
      'OPEN' => Colors.blue,
      'ASSIGNED' || 'ACCEPTED' => Colors.green,
      'CANCELLED' || 'REJECTED' || 'WITHDRAWN' => Colors.grey,
      'DISPUTED' => Colors.red,
      _ => Colors.orange,
    };

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, this.color, {super.key});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap});
  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(order.title, style: theme.textTheme.titleMedium)),
              StatusBadge(statusLabel(l10n, order.status), statusColor(order.status)),
            ]),
            const SizedBox(height: 4),
            Text('${order.categoryName} · ${order.cityName}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(children: [
              if (order.budgetText != null)
                Text(l10n.budgetRange(order.budgetText!), style: theme.textTheme.bodyMedium),
              const Spacer(),
              if (order.myBid != null)
                StatusBadge(bidStatusLabel(l10n, order.myBid!.status), statusColor(order.myBid!.status))
              else
                Text(l10n.bidsCount(order.bidsCount), style: theme.textTheme.bodySmall),
            ]),
          ]),
        ),
      ),
    );
  }
}
