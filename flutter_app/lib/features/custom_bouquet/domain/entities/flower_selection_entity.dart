class FlowerSelectionEntity {
  final String flowerId;
  final int quantity;
  final String? colorVariant;

  const FlowerSelectionEntity({
    required this.flowerId,
    required this.quantity,
    this.colorVariant,
  });
}
