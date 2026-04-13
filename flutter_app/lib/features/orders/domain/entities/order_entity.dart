class OrderEntity {
  final String id;
  final String status;
  final double totalAmount;

  const OrderEntity({
    required this.id,
    required this.status,
    required this.totalAmount,
  });
}
