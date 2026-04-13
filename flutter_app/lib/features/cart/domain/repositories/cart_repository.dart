import '../entities/cart_entity.dart';

abstract class CartRepository {
  Future<CartEntity> getCart();
  Future<void> addToCart(String productId, int quantity);
  Future<void> removeFromCart(String itemId);
  Future<void> updateCartItem(String itemId, int quantity);
  Future<void> clearCart();
}
