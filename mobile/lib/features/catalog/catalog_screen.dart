import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import 'catalog_data.dart';
import 'widgets.dart';

/// Публичный каталог мастеров: поиск по имени, фильтр по городу и специализации.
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: _onQuery,
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  value: filter.cityId,
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.allCities)),
                    for (final c in cities) DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(cityId: v)),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip(l10n.allCategories, filter.categoryId == null,
                  () => ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(categoryId: null))),
              for (final c in categories)
                _chip(c.name, filter.categoryId == c.id,
                    () => ref.read(catalogFilterProvider.notifier).update((f) => f.copyWith(categoryId: c.id))),
            ],
          ),
        ),
        Expanded(
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => ErrorRetry(onRetry: () => ref.invalidate(catalogProvider)),
            data: (items) => items.isEmpty
                ? Center(child: Text(l10n.mastersEmpty))
                : RefreshIndicator(
                    onRefresh: () async => ref.invalidate(catalogProvider),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: items.length,
                      itemBuilder: (_, i) => SpecialistCard(
                        item: items[i],
                        onTap: () => context.push('/specialists/${items[i].id}'),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );
}
