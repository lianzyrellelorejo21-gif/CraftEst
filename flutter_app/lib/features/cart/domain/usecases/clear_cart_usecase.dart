import '../repositories/cart_repository.dart';

class ClearCartUsecase {
  final CartRepository repository;

  const ClearCartUsecase(this.repository);

  Future<void> call() => repository.clearCart();
}
