import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';

num? _num(Object? v) => v is num ? v : null;

class Bid {
  Bid.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        orderId = j['orderId'] as String,
        orderTitle = j['orderTitle'] as String?,
        specialistId = j['specialistId'] as String,
        specialistName = j['specialistName'] as String? ?? '',
        ratingAvg = _num(j['ratingAvg'])?.toDouble(),
        ratingCount = j['ratingCount'] as int? ?? 0,
        price = _num(j['price'])?.round() ?? 0,
        estimatedHours = _num(j['estimatedHours'])?.toDouble(),
        message = j['message'] as String?,
        status = j['status'] as String;

  final String id;
  final String orderId;
  final String? orderTitle;
  final String specialistId;
  final String specialistName;
  final double? ratingAvg;
  final int ratingCount;
  final int price;
  final double? estimatedHours;
  final String? message;
  final String status;
}

class Order {
  Order.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        status = j['status'] as String,
        clientId = j['clientId'] as String,
        clientName = j['clientName'] as String? ?? '',
        categoryName = j['categoryName'] as String? ?? '',
        title = j['title'] as String,
        description = j['description'] as String?,
        cityName = j['cityName'] as String? ?? '',
        street = j['street'] as String?,
        addressDetails = j['addressDetails'] as String?,
        budgetFrom = _num(j['budgetFrom'])?.round(),
        budgetTo = _num(j['budgetTo'])?.round(),
        bidsCount = j['bidsCount'] as int? ?? 0,
        specialistId = j['specialistId'] as String?,
        finalPrice = _num(j['finalPrice'])?.round(),
        myBid = j['myBid'] == null ? null : Bid.fromJson(j['myBid'] as Map<String, dynamic>);

  final String id;
  final String status;
  final String clientId;
  final String clientName;
  final String categoryName;
  final String title;
  final String? description;
  final String cityName;
  final String? street; // скрыт, пока клиент не выбрал этого мастера
  final String? addressDetails;
  final int? budgetFrom;
  final int? budgetTo;
  final int bidsCount;
  final String? specialistId;
  final int? finalPrice;
  final Bid? myBid;

  String? get budgetText {
    if (budgetFrom == null && budgetTo == null) return null;
    if (budgetFrom != null && budgetTo != null) return '$budgetFrom–$budgetTo';
    return (budgetFrom ?? budgetTo).toString();
  }
}

class OrderInput {
  const OrderInput({
    required this.categoryId,
    required this.cityId,
    required this.title,
    required this.street,
    this.description,
    this.addressDetails,
    this.budgetFrom,
    this.budgetTo,
  });
  final int categoryId;
  final int cityId;
  final String title;
  final String street;
  final String? description;
  final String? addressDetails;
  final int? budgetFrom;
  final int? budgetTo;

  Map<String, dynamic> toJson() => {
        'serviceCategoryId': categoryId,
        'cityId': cityId,
        'title': title,
        'street': street,
        if (description != null) 'description': description,
        if (addressDetails != null) 'addressDetails': addressDetails,
        if (budgetFrom != null) 'budgetFrom': budgetFrom,
        if (budgetTo != null) 'budgetTo': budgetTo,
      };
}

/// Достаёт понятное сообщение об ошибке из ответа бэка.
String errorMessage(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return data['message'].toString();
    return e.message ?? e.toString();
  }
  return e.toString();
}

class OrdersRepository {
  OrdersRepository(this._dio);
  final Dio _dio;

  List<Order> _orders(Response r) =>
      (r.data['items'] as List).map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();

  Future<List<Order>> mine() async => _orders(await _dio.get('/orders', queryParameters: {'size': 50}));
  Future<List<Order>> feed() async => _orders(await _dio.get('/orders/feed', queryParameters: {'size': 50}));

  Future<Order> byId(String id) async => Order.fromJson((await _dio.get('/orders/$id')).data);

  Future<Order> create(OrderInput in_) async => Order.fromJson((await _dio.post('/orders', data: in_.toJson())).data);

  Future<Order> cancel(String id) async => Order.fromJson((await _dio.post('/orders/$id/cancel')).data);

  Future<List<Bid>> bids(String orderId) async =>
      ((await _dio.get('/orders/$orderId/bids')).data as List).map((e) => Bid.fromJson(e)).toList();

  Future<Bid> placeBid(String orderId, int price, double? hours, String? message) async => Bid.fromJson((await _dio.post(
        '/orders/$orderId/bids',
        data: {'price': price, if (hours != null) 'estimatedHours': hours, if (message != null) 'message': message},
      ))
          .data);

  Future<Order> accept(String bidId) async => Order.fromJson((await _dio.post('/bids/$bidId/accept')).data);

  Future<void> withdraw(String bidId) async => _dio.post('/bids/$bidId/withdraw');
}

final ordersRepositoryProvider = Provider((ref) => OrdersRepository(ref.watch(dioProvider)));

/// Есть ли сохранённый токен. После входа и выхода провайдер сбрасывается.
final loggedInProvider = FutureProvider<bool>((ref) async => await ref.watch(tokenStorageProvider).access != null);

final myOrdersProvider = FutureProvider.autoDispose<List<Order>>((ref) => ref.watch(ordersRepositoryProvider).mine());
final feedProvider = FutureProvider.autoDispose<List<Order>>((ref) => ref.watch(ordersRepositoryProvider).feed());

/// id и имя текущего пользователя (GET /me). Нужен, чтобы понять, чья это заявка.
final meProvider = FutureProvider.autoDispose<({String id, String name})>((ref) async {
  final r = await ref.watch(dioProvider).get('/me');
  return (id: r.data['id'] as String, name: r.data['fullName'] as String? ?? '');
});
final orderProvider =
    FutureProvider.autoDispose.family<Order, String>((ref, id) => ref.watch(ordersRepositoryProvider).byId(id));
final orderBidsProvider =
    FutureProvider.autoDispose.family<List<Bid>, String>((ref, id) => ref.watch(ordersRepositoryProvider).bids(id));
