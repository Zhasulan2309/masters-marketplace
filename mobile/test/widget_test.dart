import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_mobile/app.dart';
import 'package:marketplace_mobile/core/token_storage.dart';

/// В тестах нет Keychain/Keystore, поэтому подставляем токены в памяти.
class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this._access) : super(const FlutterSecureStorage());
  final String? _access;

  @override
  Future<String?> get access async => _access;
}

void main() {
  testWidgets('без токена показывает экран входа', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [tokenStorageProvider.overrideWithValue(_MemoryTokenStorage(null))],
      child: const MarketplaceApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Вход'), findsOneWidget);
    expect(find.text('Получить код'), findsOneWidget);
  });

  testWidgets('с токеном показывает главный экран с вкладками', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [tokenStorageProvider.overrideWithValue(_MemoryTokenStorage('token'))],
      child: const MarketplaceApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Магазин'), findsOneWidget);
  });
}
