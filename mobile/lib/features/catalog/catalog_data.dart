import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class CatalogItem {
  CatalogItem.fromJson(Map<String, dynamic> j)
      : id = j['userId'] as String,
        fullName = j['fullName'] as String,
        cityName = j['cityName'] as String? ?? '',
        categoryNames = List<String>.from(j['categoryNames'] as List? ?? const []),
        bio = j['bio'] as String?,
        experienceYears = j['experienceYears'] as int?,
        hourlyRateFrom = (j['hourlyRateFrom'] as num?)?.round(),
        isAvailable = j['isAvailable'] as bool? ?? true,
        ratingAvg = (j['ratingAvg'] as num?)?.toDouble(),
        ratingCount = j['ratingCount'] as int? ?? 0;

  final String id;
  final String fullName;
  final String cityName;
  final List<String> categoryNames;
  final String? bio; // есть только в карточке мастера
  final int? experienceYears;
  final int? hourlyRateFrom;
  final bool isAvailable;
  final double? ratingAvg;
  final int ratingCount;
}

class Dict {
  const Dict(this.id, this.name, [this.slug]);
  final int id;
  final String name;
  final String? slug;
}

/// Поиск и фильтры каталога.
class CatalogFilter {
  const CatalogFilter({this.query = '', this.cityId, this.categoryId});
  final String query;
  final int? cityId;
  final int? categoryId;

  CatalogFilter copyWith({String? query, Object? cityId = _keep, Object? categoryId = _keep}) => CatalogFilter(
        query: query ?? this.query,
        cityId: identical(cityId, _keep) ? this.cityId : cityId as int?,
        categoryId: identical(categoryId, _keep) ? this.categoryId : categoryId as int?,
      );

  @override
  bool operator ==(Object other) =>
      other is CatalogFilter && other.query == query && other.cityId == cityId && other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(query, cityId, categoryId);
}

const _keep = Object();

class CatalogRepository {
  CatalogRepository(this._dio);
  final Dio _dio;

  Future<List<CatalogItem>> search(CatalogFilter f) async {
    final r = await _dio.get('/specialists', queryParameters: {
      if (f.query.trim().isNotEmpty) 'q': f.query.trim(),
      if (f.cityId != null) 'cityId': f.cityId,
      if (f.categoryId != null) 'categoryId': f.categoryId,
      'size': 50,
    });
    return (r.data['items'] as List).map((e) => CatalogItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CatalogItem> byId(String id) async {
    final r = await _dio.get('/specialists/$id');
    return CatalogItem.fromJson(r.data as Map<String, dynamic>);
  }

  Future<List<Dict>> cities() async {
    final r = await _dio.get('/cities');
    return (r.data as List).map((e) => Dict(e['id'] as int, e['name'] as String)).toList();
  }

  Future<List<Dict>> categories() async {
    final r = await _dio.get('/service-categories');
    return (r.data as List).map((e) => Dict(e['id'] as int, e['name'] as String, e['slug'] as String?)).toList();
  }
}

final catalogRepositoryProvider = Provider((ref) => CatalogRepository(ref.watch(dioProvider)));

final catalogFilterProvider = StateProvider<CatalogFilter>((ref) => const CatalogFilter());

final catalogProvider = FutureProvider.autoDispose<List<CatalogItem>>(
    (ref) => ref.watch(catalogRepositoryProvider).search(ref.watch(catalogFilterProvider)));

final specialistProvider = FutureProvider.autoDispose.family<CatalogItem, String>(
    (ref, id) => ref.watch(catalogRepositoryProvider).byId(id));

final citiesProvider = FutureProvider((ref) => ref.watch(catalogRepositoryProvider).cities());
final categoriesProvider = FutureProvider((ref) => ref.watch(catalogRepositoryProvider).categories());
