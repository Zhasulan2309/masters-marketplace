import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_mobile/app.dart';
import 'package:marketplace_mobile/core/token_storage.dart';
import 'package:marketplace_mobile/features/catalog/catalog_data.dart';

final _fakeMaster = CatalogItem.fromJson({
  'userId': 'id-1',
  'fullName': 'Тест Мастер',
  'cityName': 'Астана',
  'categoryNames': ['Сантехник'],
  'experienceYears': 8,
  'hourlyRateFrom': 4000,
  'isAvailable': true,
  'ratingAvg': 4.7,
  'ratingCount': 12,
});

/// В тестах нет Keychain/Keystore, поэтому подставляем токены в памяти.
class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this._access) : super(const FlutterSecureStorage());
  final String? _access;

  @override
  Future<String?> get access async => _access;
}

void main() {
  testWidgets('гость видит каталог мастеров и может открыть вход', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(_MemoryTokenStorage(null)),
        catalogProvider.overrideWith((ref) async => [_fakeMaster]),
        citiesProvider.overrideWith((ref) async => <Dict>[]),
        categoriesProvider.overrideWith((ref) async => <Dict>[]),
      ],
      child: const MarketplaceApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Тест Мастер'), findsOneWidget);
    expect(find.text('4.7'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.login_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Получить код'), findsOneWidget);
  });

  testWidgets('с токеном показывает главный экран с вкладками', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(_MemoryTokenStorage('token')),
        catalogProvider.overrideWith((ref) async => [_fakeMaster]),
        citiesProvider.overrideWith((ref) async => <Dict>[]),
        categoriesProvider.overrideWith((ref) async => <Dict>[]),
      ],
      child: const MarketplaceApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Магазин'), findsOneWidget);
  });
}
