import '../datasources/remote_cart_datasource.dart';
import '../models/cart_item_model.dart';

class CartRepository {
  CartRepository(this._remote);
  final RemoteCartDatasource _remote;

  Future<List<CartItemModel>> fetchCart() => _remote.fetchCart();

  Future<void> addItem(String productId, int quantity) =>
      _remote.addItem(productId: productId, quantity: quantity);

  Future<void> updateQuantity(String itemId, int quantity) =>
      _remote.updateItem(itemId: itemId, quantity: quantity);

  Future<void> removeItem(String itemId) => _remote.removeItem(itemId);

  Future<void> clearCart() => _remote.clearCart();
}
