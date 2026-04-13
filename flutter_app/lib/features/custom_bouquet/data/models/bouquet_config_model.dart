class BouquetConfigModel {
  final String arrangementStyle;
  final String? vaseType;
  final String? wrappingType;
  final String? specialInstructions;

  const BouquetConfigModel({
    required this.arrangementStyle,
    this.vaseType,
    this.wrappingType,
    this.specialInstructions,
  });
}
