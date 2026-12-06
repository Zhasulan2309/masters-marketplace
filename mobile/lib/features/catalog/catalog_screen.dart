import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../l10n/gen/app_localizations.dart';
import '../home/auth_action.dart';
import 'catalog_data.dart';
import 'widgets.dart';

/// Главная: градиентная шапка с поиском, плитки услуг и список лучших мастеров.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onQuery(String v) {
    _debounce?.cancel();
    // Не дёргаем сервер на каждую букву
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(query: v));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(catalogFilterProvider);
    final list = ref.watch(catalogProvider);
    final cities = ref.watch(citiesProvider).valueOrNull ?? const <Dict>[];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Dict>[];

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(catalogProvider),
      edgeOffset: 120,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _Hero(onQuery: _onQuery, cities: cities, cityId: filter.cityId)),
          SliverToBoxAdapter(child: _Services(categories: categories, selected: filter.categoryId)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            sliver: SliverToBoxAdapter(
              child: Row(children: [
                Expanded(child: Text(l10n.topMasters, style: context.text.titleLarge)),
                if (list.valueOrNull != null)
                  AnimatedSwitcher(
                    duration: Motion.fast,
                    child: Text(l10n.mastersFound(list.value!.length),
                        key: ValueKey(list.value!.length), style: TextStyle(color: context.palette.muted)),
                  ),
              ]),
            ),
          ),
          list.when(
            loading: () => const SliverPadding(padding: EdgeInsets.fromLTRB(20, 8, 20, 0), sliver: SliverToBoxAdapter(child: SkeletonList())),
            error: (_, __) => SliverFillRemaining(
                hasScrollBody: false, child: ErrorRetry(onRetry: () => ref.invalidate(catalogProvider))),
            data: (items) => items.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(icon: Icons.search_off_rounded, title: l10n.mastersEmpty))
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) => FadeSlideIn(
                        key: ValueKey(items[i].id),
                        index: i,
                        child: SpecialistCard(item: items[i], onTap: () => context.push('/specialists/${items[i].id}')),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.onQuery, required this.cities, required this.cityId});
  final ValueChanged<String> onQuery;
  final List<Dict> cities;
  final int? cityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [p.heroStart, p.heroEnd], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.xl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _CityButton(cities: cities, cityId: cityId),
              const Spacer(),
              const AuthAction(onDark: true),
            ]),
            const SizedBox(height: 12),
            FadeSlideIn(
              child: Text(l10n.heroTitle,
                  style: context.text.headlineMedium?.copyWith(color: Colors.white, height: 1.15)),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FadeSlideIn(
                index: 2,
                child: TextField(
                  onChanged: onQuery,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    fillColor: context.scheme.surface,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.md), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.md), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CityButton extends ConsumerWidget {
  const _CityButton({required this.cities, required this.cityId});
  final List<Dict> cities;
  final int? cityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final label = cities.where((c) => c.id == cityId).map((c) => c.name).firstOrNull ?? l10n.allCities;
    return PopupMenuButton<int?>(
      tooltip: '',
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      onSelected: (v) => ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(cityId: v)),
      itemBuilder: (_) => [
        PopupMenuItem<int?>(value: null, child: Text(l10n.allCities)),
        for (final c in cities) PopupMenuItem<int?>(value: c.id, child: Text(c.name)),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.place_rounded, size: 18, color: Colors.white),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: Motion.fast,
            child: Text(label, key: ValueKey(label), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
        ]),
      ),
    );
  }
}

class _Services extends ConsumerWidget {
  const _Services({required this.categories, required this.selected});
  final List<Dict> categories;
  final int? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void select(int? id) => ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(categoryId: id));
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(l10n.servicesTitle, style: context.text.titleLarge),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _ServiceTile(icon: Icons.apps_rounded, label: l10n.allCategories, selected: selected == null, onTap: () => select(null)),
              for (var i = 0; i < categories.length; i++)
                FadeSlideIn(
                  index: i + 1,
                  dy: 0,
                  child: _ServiceTile(
                    icon: categoryIcon(categories[i].slug),
                    label: categories[i].name,
                    selected: selected == categories[i].id,
                    onTap: () => select(selected == categories[i].id ? null : categories[i].id),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Pressable(
        onTap: onTap,
        haptic: true,
        radius: Radii.lg,
        child: AnimatedContainer(
          duration: Motion.normal,
          curve: Motion.enter,
          width: 92,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : scheme.surface,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: selected ? scheme.primary : p.border),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(
              duration: Motion.normal,
              curve: Motion.overshoot,
              scale: selected ? 1.12 : 1,
              child: Icon(icon, size: 28, color: selected ? scheme.onPrimary : scheme.primary),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: selected ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
