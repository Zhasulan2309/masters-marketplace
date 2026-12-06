import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import 'catalog_data.dart';

/// Круг с первой буквой имени: фото мастеров появятся позже.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.radius = 28});
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(fontSize: radius * 0.8, color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class RatingLabel extends StatelessWidget {
  const RatingLabel(this.item, {super.key});
  final CatalogItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (item.ratingAvg == null) {
      return Text(l10n.noRatingYet, style: Theme.of(context).textTheme.bodySmall);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF5A623)),
      const SizedBox(width: 2),
      Text(item.ratingAvg!.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(width: 6),
      Text(l10n.reviewsCount(item.ratingCount), style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

class SpecialistCard extends StatelessWidget {
  const SpecialistCard({super.key, required this.item, required this.onTap});
  final CatalogItem item;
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(item.fullName),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.fullName, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(item.categoryNames.join(', '), style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    RatingLabel(item),
                    const SizedBox(height: 6),
                    Wrap(spacing: 12, children: [
                      Text(item.cityName, style: theme.textTheme.bodySmall),
                      if (item.experienceYears != null)
                        Text(l10n.experienceYears(item.experienceYears!), style: theme.textTheme.bodySmall),
                    ]),
                  ],
                ),
              ),
              if (item.hourlyRateFrom != null)
                Text(l10n.rateFrom(item.hourlyRateFrom.toString()),
                    style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(l10n.loadError),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
      ]),
    );
  }
}
