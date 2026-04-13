import '../datasources/remote_product_datasource.dart';
import '../models/product_model.dart';

class ProductRepository {
  ProductRepository(this._remote);
  final RemoteProductDatasource _remote;

  Future<List<ProductModel>> getProducts({
    int page = 1,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool availableOnly = false,
    String? sortBy,
  }) => _remote.fetchProducts(
    page: page,
    categoryId: categoryId,
    minPrice: minPrice,
    maxPrice: maxPrice,
    minRating: minRating,
    availableOnly: availableOnly,
    sortBy: sortBy,
  );

  Future<ProductModel> getProduct(String id) => _remote.fetchProduct(id);

  Future<List<ProductModel>> search(
    String q, {
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool availableOnly = false,
    String? sortBy,
  }) => _remote.search(
    q,
    categoryId: categoryId,
    minPrice: minPrice,
    maxPrice: maxPrice,
    minRating: minRating,
    availableOnly: availableOnly,
    sortBy: sortBy,
  );
}
