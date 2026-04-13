import '../entities/product_entity.dart';

abstract class ProductRepositoryContract {
  Future<List<ProductEntity>> getProducts();
}
