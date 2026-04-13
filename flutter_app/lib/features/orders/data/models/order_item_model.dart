class OrderItemModel {
  OrderItemModel({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.productName,
    this.imageUrls,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final raw = json['image_urls'];
    List<String>? urls;
    if (raw is List) {
      urls = raw.map((e) => e.toString()).toList();
    }
    return OrderItemModel(
      productId: json['product_id'] as String,
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: num.tryParse(json['unit_price'].toString()) ?? 0,
      subtotal: num.tryParse(json['subtotal'].toString()) ?? 0,
      productName: json['product_name'] as String?,
      imageUrls: urls,
    );
  }

  final String productId;
  final int quantity;
  final num unitPrice;
  final num subtotal;
  final String? productName;
  final List<String>? imageUrls;
}
