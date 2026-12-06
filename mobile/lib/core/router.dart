import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_screen.dart';
import '../features/catalog/specialist_screen.dart';
import '../features/orders/create_order_screen.dart';
import '../features/orders/order_screen.dart';
import '../features/home/home_screen.dart';
import 'token_storage.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final tokens = ref.watch(tokenStorageProvider);
  return GoRouter(
    initialLocation: '/',
    // Каталог мастеров открыт всем; авторизованного со страницы входа уводим на главную
    redirect: (context, state) async {
      final loggedIn = await tokens.access != null;
      if (loggedIn && state.matchedLocation == '/login') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/orders/new', builder: (_, __) => const CreateOrderScreen()),
      GoRoute(path: '/orders/:id', builder: (_, state) => OrderScreen(id: state.pathParameters['id']!)),
      GoRoute(
        path: '/specialists/:id',
        builder: (_, state) => SpecialistScreen(id: state.pathParameters['id']!),
      ),
    ],
  );
});
