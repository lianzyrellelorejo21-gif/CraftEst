class BouquetConfigEntity {
  final String arrangementStyle;
  final String? vaseType;
  final String? wrappingType;

  const BouquetConfigEntity({
    required this.arrangementStyle,
    this.vaseType,
    this.wrappingType,
  });
}
