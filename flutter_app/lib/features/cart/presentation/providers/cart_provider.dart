import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../../../core/services/api_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/remote_cart_datasource.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/repositories/cart_repository.dart';

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepository(RemoteCartDatasource(ref.watch(dioProvider))),
);

final cartProvider = AsyncNotifierProvider<CartNotifier, List<CartItemModel>>(
  CartNotifier.new,
);

class CartNotifier extends AsyncNotifier<List<CartItemModel>> {
  CartRepository get _repo => ref.read(cartRepositoryProvider);

  @override
  Future<List<CartItemModel>> build() => _fetchCartWithAuthGuard();

  Future<List<CartItemModel>> _fetchCartWithAuthGuard() async {
    try {
      return await _repo.fetchCart();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await ref.read(sessionProvider.notifier).signOut();
      }
      rethrow;
    }
  }

  Future<void> addToCart(String productId, int quantity) async {
    await _repo.addItem(productId, quantity);
    state = await AsyncValue.guard(_fetchCartWithAuthGuard);
  }

  Future<void> setQuantity(String itemId, int quantity) async {
    if (quantity < 1) {
      await removeLine(itemId);
      return;
    }
    await _repo.updateQuantity(itemId, quantity);
    state = await AsyncValue.guard(_fetchCartWithAuthGuard);
  }

  Future<void> removeLine(String itemId) async {
    await _repo.removeItem(itemId);
    state = await AsyncValue.guard(_fetchCartWithAuthGuard);
  }

  Future<void> clear() async {
    await _repo.clearCart();
    state = await AsyncValue.guard(_fetchCartWithAuthGuard);
  }
}
