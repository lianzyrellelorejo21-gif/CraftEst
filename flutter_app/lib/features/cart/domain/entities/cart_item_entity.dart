class CartItemEntity {
  final String id;
  final String productId;
  final int quantity;

  const CartItemEntity({
    required this.id,
    required this.productId,
    required this.quantity,
  });
}
