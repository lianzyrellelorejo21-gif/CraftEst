class OrderItemEntity {
  final String productId;
  final int quantity;
  final double unitPrice;

  const OrderItemEntity({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });
}
