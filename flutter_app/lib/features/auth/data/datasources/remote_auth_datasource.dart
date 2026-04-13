import 'package:dio/dio.dart';

/// Thin REST wrapper — prefer [AuthService] from core.
class RemoteAuthDatasource {
  RemoteAuthDatasource(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return res.data!;
  }
}
