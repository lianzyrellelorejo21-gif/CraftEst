import '../entities/product_entity.dart';
import '../repositories/product_repository.dart';

class GetProductsUsecase {
  GetProductsUsecase(this._repo);
  final ProductRepositoryContract _repo;

  Future<List<ProductEntity>> call() => _repo.getProducts();
}
