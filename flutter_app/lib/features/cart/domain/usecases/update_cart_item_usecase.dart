import '../repositories/cart_repository.dart';

class UpdateCartItemUsecase {
  final CartRepository repository;

  const UpdateCartItemUsecase(this.repository);

  Future<void> call(String itemId, int quantity) {
    return repository.updateCartItem(itemId, quantity);
  }
}
