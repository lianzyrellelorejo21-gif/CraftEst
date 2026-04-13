import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../../../core/services/api_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/remote_order_datasource.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(RemoteOrderDatasource(ref.watch(dioProvider))),
);

final ordersProvider = FutureProvider<List<OrderModel>>((ref) async {
  final repo = ref.watch(orderRepositoryProvider);
  try {
    return await repo.fetchOrders();
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      await ref.read(sessionProvider.notifier).signOut();
    }
    rethrow;
  }
});

final orderDetailProvider = FutureProvider.family<OrderModel, String>((
  ref,
  id,
) async {
  final repo = ref.watch(orderRepositoryProvider);
  try {
    return await repo.fetchOrder(id);
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      await ref.read(sessionProvider.notifier).signOut();
    }
    rethrow;
  }
});
