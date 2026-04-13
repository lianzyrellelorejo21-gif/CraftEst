import 'package:dio/dio.dart';

import 'exceptions.dart';

Object mapDioError(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map && data['error'] is String) {
      return AppException(
        data['error'] as String,
        statusCode: e.response?.statusCode,
      );
    }
    return AppException(
      e.message ?? 'Request failed',
      statusCode: e.response?.statusCode,
    );
  }
  return e;
}
