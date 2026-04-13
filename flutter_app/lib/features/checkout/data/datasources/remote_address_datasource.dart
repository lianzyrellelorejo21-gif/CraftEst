import 'package:dio/dio.dart';

import '../models/delivery_address_model.dart';

class RemoteAddressDatasource {
  RemoteAddressDatasource(this._dio);
  final Dio _dio;

  Future<List<DeliveryAddressModel>> fetchAddresses() async {
    final res = await _dio.get<Map<String, dynamic>>('/addresses');
    final list = res.data?['data'] as List<dynamic>? ?? [];
    return list
        .map((e) => DeliveryAddressModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<DeliveryAddressModel> createAddress({
    String? label,
    required String streetAddress,
    required String city,
    String? state,
    String? postalCode,
    String? country,
    bool isDefault = true,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/addresses',
      data: {
        'label': ?label,
        'street_address': streetAddress,
        'city': city,
        'state': ?state,
        'postal_code': ?postalCode,
        'country': ?country,
        'is_default': isDefault,
      },
    );
    return DeliveryAddressModel.fromJson(res.data!);
  }
}
