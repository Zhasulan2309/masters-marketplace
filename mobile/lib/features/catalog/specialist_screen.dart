import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/gen/app_localizations.dart';
import 'catalog_data.dart';
import 'widgets.dart';

/// Публичная карточка мастера. Контактов здесь нет: связь будет через заявку и чат.
class SpecialistScreen extends ConsumerWidget {
  const SpecialistScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(specialistProvider(id));

    return Scaffold(
      appBar: AppBar(),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(specialistProvider(id))),
        data: (s) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(children: [
              InitialsAvatar(s.fullName, radius: 36),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.fullName, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(s.categoryNames.join(', ')),
                  const SizedBox(height: 6),
                  RatingLabel(s),
                ]),
              ),
            ]),
            const SizedBox(height: 20),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(avatar: const Icon(Icons.place_outlined, size: 18), label: Text(s.cityName)),
              if (s.experienceYears != null) Chip(label: Text(l10n.experienceYears(s.experienceYears!))),
              if (s.hourlyRateFrom != null) Chip(label: Text(l10n.rateFrom(s.hourlyRateFrom.toString()))),
              Chip(
                avatar: Icon(Icons.circle, size: 12, color: s.isAvailable ? Colors.green : Colors.grey),
                label: Text(s.isAvailable ? l10n.availableNow : l10n.unavailableNow),
              ),
            ]),
            if (s.bio != null && s.bio!.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.aboutMaster, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(s.bio!, style: theme.textTheme.bodyLarge),
            ],
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.hireSoon))),
              child: Text(l10n.hireMaster),
            ),
          ],
        ),
      ),
    );
  }
}
