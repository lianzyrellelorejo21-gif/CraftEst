class CartItemModel {
  CartItemModel({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.name,
    required this.price,
    this.imageUrls = const [],
    this.stockQuantity = 0,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final raw = json['image_urls'];
    List<String> urls = [];
    if (raw is List) {
      urls = raw.map((e) => e.toString()).toList();
    }
    return CartItemModel(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      quantity: json['quantity'] as int? ?? 1,
      name: json['name'] as String? ?? '',
      price: num.tryParse(json['price'].toString()) ?? 0,
      imageUrls: urls,
      stockQuantity: json['stock_quantity'] as int? ?? 0,
    );
  }

  final String id;
  final String productId;
  final int quantity;
  final String name;
  final num price;
  final List<String> imageUrls;
  final int stockQuantity;

  num get lineTotal => price * quantity;
}
