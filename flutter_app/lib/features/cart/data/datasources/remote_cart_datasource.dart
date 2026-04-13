import 'package:dio/dio.dart';

import '../models/cart_item_model.dart';

class RemoteCartDatasource {
  RemoteCartDatasource(this._dio);
  final Dio _dio;

  Future<List<CartItemModel>> fetchCart() async {
    final res = await _dio.get<Map<String, dynamic>>('/cart');
    final data = res.data?['data'];
    List<dynamic> list;
    if (data is List<dynamic>) {
      // Backward-compatible shape: { data: [...] }
      list = data;
    } else if (data is Map<String, dynamic>) {
      // Current shape: { data: { products: [...], custom_bouquets: [...] } }
      list = (data['products'] as List<dynamic>?) ?? const [];
    } else {
      list = const [];
    }
    return list
        .map((e) => CartItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> addItem({required String productId, int quantity = 1}) async {
    await _dio.post(
      '/cart/items',
      data: {'product_id': productId, 'quantity': quantity},
    );
  }

  Future<void> updateItem({
    required String itemId,
    required int quantity,
  }) async {
    await _dio.patch('/cart/items/$itemId', data: {'quantity': quantity});
  }

  Future<void> removeItem(String itemId) async {
    await _dio.delete('/cart/items/$itemId');
  }

  Future<void> clearCart() async {
    await _dio.delete('/cart');
  }
}
