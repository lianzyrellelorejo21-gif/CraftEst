import 'package:dio/dio.dart';

import '../models/order_model.dart';

class RemoteOrderDatasource {
  RemoteOrderDatasource(this._dio);
  final Dio _dio;

  Future<List<OrderModel>> fetchOrders() async {
    final res = await _dio.get<Map<String, dynamic>>('/orders');
    final list = res.data?['data'] as List<dynamic>? ?? [];
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> fetchOrder(String id) async {
    final res = await _dio.get<Map<String, dynamic>>('/orders/$id');
    return OrderModel.fromJson(res.data!);
  }

  Future<OrderModel> createOrder({
    required String deliveryAddressId,
    String? deliveryDate,
    String? deliveryTimeSlot,
    String? specialInstructions,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/orders',
      data: {
        'delivery_address_id': deliveryAddressId,
        if (deliveryDate != null && deliveryDate.isNotEmpty)
          'delivery_date': deliveryDate,
        if (deliveryTimeSlot != null && deliveryTimeSlot.isNotEmpty)
          'delivery_time_slot': deliveryTimeSlot,
        if (specialInstructions != null && specialInstructions.isNotEmpty)
          'special_instructions': specialInstructions,
      },
    );
    return OrderModel.fromJson(res.data!);
  }

  Future<void> cancelOrder(String id) async {
    await _dio.delete('/orders/$id');
  }
}
