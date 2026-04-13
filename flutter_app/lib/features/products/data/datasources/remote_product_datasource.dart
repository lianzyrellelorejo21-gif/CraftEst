import 'package:dio/dio.dart';

import '../models/product_model.dart';

class RemoteProductDatasource {
  RemoteProductDatasource(this._dio);
  final Dio _dio;

  Future<List<ProductModel>> fetchProducts({
    int page = 1,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool availableOnly = false,
    String? sortBy,
  }) async {
    final q = <String, dynamic>{'page': page, 'limit': 20};
    if (categoryId != null) q['category_id'] = categoryId;
    if (minPrice != null) q['min_price'] = minPrice;
    if (maxPrice != null) q['max_price'] = maxPrice;
    if (minRating != null) q['min_rating'] = minRating;
    if (availableOnly) q['available'] = true;
    if (sortBy != null && sortBy.isNotEmpty) q['sort_by'] = sortBy;
    final res = await _dio.get<Map<String, dynamic>>(
      '/products',
      queryParameters: q,
    );
    final list = res.data?['data'] as List<dynamic>? ?? [];
    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductModel> fetchProduct(String id) async {
    final res = await _dio.get<Map<String, dynamic>>('/products/$id');
    return ProductModel.fromJson(res.data!);
  }

  Future<List<ProductModel>> search(
    String q, {
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool availableOnly = false,
    String? sortBy,
  }) async {
    if (q.isEmpty) return [];
    final qp = <String, dynamic>{'q': q};
    if (categoryId != null) qp['category_id'] = categoryId;
    if (minPrice != null) qp['min_price'] = minPrice;
    if (maxPrice != null) qp['max_price'] = maxPrice;
    if (minRating != null) qp['min_rating'] = minRating;
    if (availableOnly) qp['available'] = true;
    if (sortBy != null && sortBy.isNotEmpty) qp['sort_by'] = sortBy;
    final res = await _dio.get<Map<String, dynamic>>(
      '/products/search',
      queryParameters: qp,
    );
    final list = res.data?['data'] as List<dynamic>? ?? [];
    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
