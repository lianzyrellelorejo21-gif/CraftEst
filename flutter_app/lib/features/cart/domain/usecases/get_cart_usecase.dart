import '../entities/cart_entity.dart';
import '../repositories/cart_repository.dart';

class GetCartUsecase {
  final CartRepository repository;

  const GetCartUsecase(this.repository);

  Future<CartEntity> call() => repository.getCart();
}
