import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import '../../config/api_config.dart';
import 'storage_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Bootstrap SharedPreferences in main.dart'),
);

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(ref.watch(sharedPreferencesProvider)),
);

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final fallbacks = ApiConfig.fallbackBaseUrls;
  var activeBaseUrl = ApiConfig.baseUrl;
  Future<String?>? refreshInFlight;

  final dio = Dio(
    BaseOptions(
      baseUrl: activeBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  Future<String?> refreshAccessToken() async {
    if (refreshInFlight != null) {
      return refreshInFlight;
    }
    final refreshToken = storage.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final future = () async {
      try {
        final refreshBaseUrl = dio.options.baseUrl;
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: refreshBaseUrl,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 30),
            headers: {'Content-Type': 'application/json'},
          ),
        );
        final res = await refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          data: {'refreshToken': refreshToken},
        );
        final data = res.data;
        if (data == null) return null;
        final newAccess = data['accessToken'] as String?;
        final newRefresh = data['refreshToken'] as String?;
        if (newAccess == null || newRefresh == null) return null;
        await storage.setTokens(access: newAccess, refresh: newRefresh);
        return newAccess;
      } catch (_) {
        await storage.clearTokens();
        return null;
      } finally {
        refreshInFlight = null;
      }
    }();

    refreshInFlight = future;
    return future;
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final t = storage.accessToken;
        if (t != null) {
          options.headers['Authorization'] = 'Bearer $t';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        final statusCode = error.response?.statusCode;
        final path = error.requestOptions.path;
        final isAuthEndpoint =
            path.contains('/auth/login') ||
            path.contains('/auth/register') ||
            path.contains('/auth/refresh-token') ||
            path.contains('/auth/logout');
        final alreadyRetried401 =
            error.requestOptions.extra['retriedAfter401'] == true;
        if (statusCode == 401 && !isAuthEndpoint && !alreadyRetried401) {
          final refreshedAccess = await refreshAccessToken();
          if (refreshedAccess != null) {
            final retryOptions = error.requestOptions.copyWith(
              headers: {
                ...error.requestOptions.headers,
                'Authorization': 'Bearer $refreshedAccess',
              },
              extra: {
                ...error.requestOptions.extra,
                'retriedAfter401': true,
              },
            );
            final retried = await dio.fetch<dynamic>(retryOptions);
            return handler.resolve(retried);
          }
        }

        final isConnError =
            error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout;
        final alreadyRetried =
            error.requestOptions.extra['retriedWithFallback'] == true;
        if (!isConnError || alreadyRetried) {
          return handler.next(error);
        }

        for (final candidate in fallbacks) {
          if (candidate == activeBaseUrl) continue;
          try {
            final retryOptions = error.requestOptions.copyWith(
              baseUrl: candidate,
              extra: {
                ...error.requestOptions.extra,
                'retriedWithFallback': true,
              },
            );
            final response = await dio.fetch<dynamic>(retryOptions);
            activeBaseUrl = candidate;
            dio.options.baseUrl = candidate;
            if (kDebugMode) {
              // ignore: avoid_print
              print('API base URL switched to: $candidate');
            }
            return handler.resolve(response);
          } catch (_) {
            // continue to next candidate
          }
        }
        return handler.next(error);
      },
    ),
  );
  return dio;
});
