class ProductModel {
  ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.categoryId,
    this.categoryName,
    this.stockQuantity = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.imageUrls = const [],
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final raw = json['image_urls'];
    List<String> urls = [];
    if (raw is List) {
      urls = raw.map((e) => e.toString()).toList();
    }
    return ProductModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: num.tryParse(json['price'].toString()) ?? 0,
      categoryId: json['category_id'] as String?,
      categoryName: json['category_name'] as String?,
      stockQuantity: json['stock_quantity'] as int? ?? 0,
      rating: num.tryParse(json['rating']?.toString() ?? '0') ?? 0,
      reviewCount: json['review_count'] as int? ?? 0,
      imageUrls: urls,
    );
  }

  final String id;
  final String name;
  final String? description;
  final num price;
  final String? categoryId;
  final String? categoryName;
  final int stockQuantity;
  final num rating;
  final int reviewCount;
  final List<String> imageUrls;
}
