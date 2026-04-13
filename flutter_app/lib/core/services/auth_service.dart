import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/api_config.dart';
import 'api_service.dart';
import 'storage_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) =>
      AuthService(ref.watch(dioProvider), ref.watch(storageServiceProvider)),
);

class AuthService {
  AuthService(this._dio, this._storage);
  final Dio _dio;
  final StorageService _storage;

  Future<void> login({required String email, required String password}) async {
    try {
      await _ensureBackendReachable();
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      final data = res.data!;
      await _storage.setTokens(
        access: data['accessToken'] as String,
        refresh: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw Exception(_friendlyAuthError(e));
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String phoneNumber,
    required String firstName,
    required String lastName,
  }) async {
    try {
      await _ensureBackendReachable();
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'email': email,
          'password': password,
          'phone_number': phoneNumber,
          'first_name': firstName,
          'last_name': lastName,
        },
      );
      final data = res.data!;
      await _storage.setTokens(
        access: data['accessToken'] as String,
        refresh: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw Exception(_friendlyAuthError(e));
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {
      /* still clear local tokens */
    }
    await _storage.clearTokens();
  }

  bool get isSignedIn => _storage.accessToken != null;

  Future<void> _ensureBackendReachable() async {
    final candidates = ApiConfig.fallbackBaseUrls;
    for (final apiBase in candidates) {
      final origin = apiBase.replaceFirst(RegExp(r'/api/?$'), '');
      try {
        final probe = Dio(
          BaseOptions(
            baseUrl: origin,
            connectTimeout: const Duration(seconds: 3),
            receiveTimeout: const Duration(seconds: 3),
          ),
        );
        final res = await probe.get<Map<String, dynamic>>('/health');
        if (res.data?['ok'] == true) {
          _dio.options.baseUrl = apiBase;
          return;
        }
      } catch (_) {
        // try next candidate
      }
    }
    throw Exception(
      'Cannot reach backend API. Start backend server (`cd backend/server && npm run start`) and make sure /health is reachable on port 3001.',
    );
  }

  String _friendlyAuthError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['error'] is String) {
      final msg = (data['error'] as String).trim();
      if (msg.toLowerCase() == 'invalid credentials') {
        return 'Invalid credentials. Check email spelling and password. If you just registered, make sure you are logging in with the exact same email.';
      }
      return msg;
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach backend API. Start backend server at http://127.0.0.1:3001 and restart app.';
    }
    return e.message ?? 'Authentication request failed.';
  }
}
