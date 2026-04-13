class FlowerSelectionModel {
  final String flowerId;
  final int quantity;
  final String? colorVariant;

  const FlowerSelectionModel({
    required this.flowerId,
    required this.quantity,
    this.colorVariant,
  });
}
