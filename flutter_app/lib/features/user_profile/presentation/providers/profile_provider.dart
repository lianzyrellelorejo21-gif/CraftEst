import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';

final profileLoadingProvider = StateProvider<bool>((ref) => false);

final adminOverviewProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/admin/overview');
  return res.data ?? <String, dynamic>{};
});

final adminTodaySummaryProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/admin/dashboard/today');
  return res.data ?? <String, dynamic>{};
});

final adminLowStockProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/admin/inventory/low-stock');
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

final adminAttentionProvider = FutureProvider<Map<String, int>>((ref) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/orders',
    queryParameters: {'limit': 200},
  );
  final now = DateTime.now();
  final rows = (res.data?['data'] as List<dynamic>? ?? const [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  var stuckPending = 0;
  var codUnconfirmed = 0;
  for (final row in rows) {
    final status = (row['status'] ?? '').toString().toLowerCase();
    final paymentStatus = (row['payment_status'] ?? '')
        .toString()
        .toLowerCase();
    final createdAt = DateTime.tryParse((row['created_at'] ?? '').toString());

    if (status == 'pending' && createdAt != null) {
      if (now.difference(createdAt).inHours >= 2) {
        stuckPending++;
      }
    }

    if ((status == 'delivered' || status == 'completed') &&
        paymentStatus != 'completed') {
      codUnconfirmed++;
    }
  }

  return {'stuck_pending': stuckPending, 'cod_unconfirmed': codUnconfirmed};
});

final adminOrderPipelineProvider = FutureProvider<Map<String, int>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/orders',
    queryParameters: {'limit': 300},
  );
  final rows = (res.data?['data'] as List<dynamic>? ?? const [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  final counts = <String, int>{
    'pending': 0,
    'processing': 0,
    'ready': 0,
    'out_for_delivery': 0,
    'delivered': 0,
  };

  for (final row in rows) {
    final s = (row['status'] ?? '').toString().toLowerCase();
    if (counts.containsKey(s)) {
      counts[s] = (counts[s] ?? 0) + 1;
    }
  }

  return counts;
});

final sellerOverviewProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/seller/overview');
  return res.data ?? <String, dynamic>{};
});

String extractApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['error'] is String) return data['error'] as String;
    return error.message ?? 'Request failed';
  }
  return 'Something went wrong';
}
