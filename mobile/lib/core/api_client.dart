import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'token_storage.dart';

/// Dio с автоподстановкой токена и однократным обновлением по refresh при 401.
Dio createDio(TokenStorage tokens) {
  final dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    // Названия городов и категорий приходят на языке устройства (kk или ru)
    headers: {'Accept-Language': PlatformDispatcher.instance.locale.languageCode == 'kk' ? 'kk' : 'ru'},
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await tokens.access;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (e, handler) async {
      final req = e.requestOptions;
      final isAuthCall = req.path.startsWith('/auth/');
      if (e.response?.statusCode != 401 || isAuthCall || req.extra['retried'] == true) {
        return handler.next(e);
      }
      final refresh = await tokens.refresh;
      if (refresh == null) return handler.next(e);
      try {
        // отдельный Dio без интерцептора, чтобы не зациклиться
        final plain = Dio(BaseOptions(baseUrl: apiBaseUrl));
        final r = await plain.post('/auth/refresh', data: {'refreshToken': refresh});
        await tokens.save(r.data['accessToken'] as String, r.data['refreshToken'] as String);
        req.extra['retried'] = true;
        req.headers['Authorization'] = 'Bearer ${r.data['accessToken']}';
        handler.resolve(await dio.fetch(req));
      } on DioException {
        await tokens.clear();
        handler.next(e);
      }
    },
  ));
  return dio;
}

final dioProvider = Provider<Dio>((ref) => createDio(ref.watch(tokenStorageProvider)));
