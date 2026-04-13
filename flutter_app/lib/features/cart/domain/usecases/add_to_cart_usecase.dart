import '../repositories/cart_repository.dart';

class AddToCartUsecase {
  final CartRepository repository;

  const AddToCartUsecase(this.repository);

  Future<void> call(String productId, int quantity) {
    return repository.addToCart(productId, quantity);
  }
}
