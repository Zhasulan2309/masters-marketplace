import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import '../orders/orders_data.dart';
import 'catalog_data.dart';
import 'widgets.dart';

/// Публичная карточка мастера. Контактов здесь нет: связь будет через заявку и чат.
class SpecialistScreen extends ConsumerWidget {
  const SpecialistScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(specialistProvider(id));
    return Scaffold(
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Scaffold(appBar: AppBar(), body: ErrorRetry(onRetry: () => ref.invalidate(specialistProvider(id)))),
        data: (s) => _Content(s: s),
      ),
      bottomNavigationBar: data.valueOrNull == null ? null : _HireBar(s: data.value!),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.s});
  final CatalogItem s;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    return CustomScrollView(slivers: [
      SliverAppBar(
        pinned: true,
        expandedHeight: 250,
        backgroundColor: p.heroEnd,
        foregroundColor: Colors.white,
        leading: Padding(
          padding: const EdgeInsets.all(4),
          child: IconButton(
            style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.18)),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => context.pop(),
          ),
        ),
        flexibleSpace: FlexibleSpaceBar(
          collapseMode: CollapseMode.parallax,
          background: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [p.heroStart, p.heroEnd], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: GradientAvatar(s.fullName, radius: 44, heroTag: 'avatar-${s.id}'),
                  ),
                  const SizedBox(height: 14),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text(s.fullName,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleLarge?.copyWith(color: Colors.white, fontSize: 24)),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                  ]),
                  const SizedBox(height: 4),
                  Text(s.categoryNames.join(' · '), style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                ]),
              ),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        sliver: SliverList.list(children: [
          FadeSlideIn(
            child: Row(children: [
              Expanded(
                child: _Stat(
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  value: s.ratingAvg?.toStringAsFixed(1) ?? '—',
                  label: s.ratingAvg == null ? l10n.noRatingYet : l10n.reviewsCount(s.ratingCount),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Stat(
                  icon: Icons.workspace_premium_rounded,
                  iconColor: context.scheme.primary,
                  value: s.experienceYears?.toString() ?? '—',
                  label: l10n.yearsUnit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Stat(
                  icon: Icons.payments_rounded,
                  iconColor: p.success,
                  value: s.hourlyRateFrom?.toString() ?? '—',
                  label: l10n.perHourUnit,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            index: 1,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(s.cityName, icon: Icons.place_rounded, fg: context.scheme.primary, bg: context.scheme.primaryContainer),
              Pill(
                s.isAvailable ? l10n.availableNow : l10n.unavailableNow,
                icon: Icons.circle,
                fg: s.isAvailable ? p.success : p.muted,
                bg: s.isAvailable ? p.successSoft : p.surfaceAlt,
              ),
            ]),
          ),
          if (s.bio != null && s.bio!.isNotEmpty) ...[
            const SizedBox(height: 24),
            FadeSlideIn(
              index: 2,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.aboutMaster, style: context.text.titleLarge),
                const SizedBox(height: 8),
                Text(s.bio!, style: context.text.bodyLarge?.copyWith(height: 1.5)),
              ]),
            ),
          ],
          const SizedBox(height: 24),
          FadeSlideIn(
            index: 3,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: p.successSoft, borderRadius: BorderRadius.circular(Radii.lg)),
              child: Row(children: [
                Icon(Icons.shield_rounded, color: p.success),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l10n.verifiedNote,
                      style: TextStyle(color: p.success, fontWeight: FontWeight.w600, height: 1.3)),
                ),
              ]),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.iconColor, required this.value, required this.label});
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: context.scheme.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: context.palette.border),
        ),
        child: Column(children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          Text(value, style: context.text.titleLarge),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.palette.muted, fontSize: 12)),
        ]),
      );
}

/// Закреплённая внизу кнопка: всегда под рукой и не перекрывается жестами системы.
class _HireBar extends ConsumerWidget {
  const _HireBar({required this.s});
  final CatalogItem s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton.icon(
            icon: const Icon(Icons.add_task_rounded),
            label: Text(l10n.hireMaster),
            onPressed: () {
              final loggedIn = ref.read(loggedInProvider).valueOrNull ?? false;
              context.push(loggedIn ? '/orders/new' : '/login');
            },
          ),
        ),
      ),
    );
  }
}
