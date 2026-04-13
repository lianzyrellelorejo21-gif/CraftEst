import '../repositories/cart_repository.dart';

class RemoveFromCartUsecase {
  final CartRepository repository;

  const RemoveFromCartUsecase(this.repository);

  Future<void> call(String itemId) => repository.removeFromCart(itemId);
}
