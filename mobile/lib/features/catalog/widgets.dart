import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import 'catalog_data.dart';

/// Старое имя оставлено для экранов заявок.
class InitialsAvatar extends GradientAvatar {
  const InitialsAvatar(super.name, {super.key, super.radius});
}

class RatingPill extends StatelessWidget {
  const RatingPill({super.key, required this.rating, required this.count});
  final double? rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    if (rating == null) {
      return Text(l10n.noRatingYet, style: TextStyle(color: p.muted, fontSize: 13));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
      const SizedBox(width: 3),
      Text(rating!.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(width: 5),
      Text('(${l10n.reviewsCount(count)})', style: TextStyle(color: p.muted, fontSize: 13)),
    ]);
  }
}

/// Оставлено для совместимости со старыми экранами.
class RatingLabel extends StatelessWidget {
  const RatingLabel(this.item, {super.key});
  final CatalogItem item;

  @override
  Widget build(BuildContext context) => RatingPill(rating: item.ratingAvg, count: item.ratingCount);
}

class SpecialistCard extends StatelessWidget {
  const SpecialistCard({super.key, required this.item, required this.onTap});
  final CatalogItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GradientAvatar(item.fullName, radius: 30, heroTag: 'avatar-${item.id}'),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(
                      child: Text(item.fullName,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleMedium),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.verified_rounded, size: 18, color: context.scheme.primary),
                  ]),
                  const SizedBox(height: 2),
                  Text(item.categoryNames.join(', '),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted)),
                  const SizedBox(height: 8),
                  RatingPill(rating: item.ratingAvg, count: item.ratingCount),
                  const SizedBox(height: 10),
                  Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    _meta(Icons.place_outlined, item.cityName, p.muted),
                    if (item.experienceYears != null)
                      _meta(Icons.workspace_premium_outlined, l10n.experienceYears(item.experienceYears!), p.muted),
                  ]),
                ]),
              ),
              if (item.hourlyRateFrom != null) ...[
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${item.hourlyRateFrom}',
                      style: context.text.titleMedium?.copyWith(color: context.scheme.primary)),
                  Text(l10n.perHourUnit, style: TextStyle(color: p.muted, fontSize: 12)),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: color, fontSize: 13)),
      ]);
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      title: l10n.loadError,
      action: SizedBox(
        width: 180,
        child: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.retry),
        ),
      ),
    );
  }
}
