import '../entities/order_entity.dart';
import '../repositories/order_repository.dart';

class CreateOrderUsecase {
  final OrderRepository repository;

  const CreateOrderUsecase(this.repository);

  Future<OrderEntity> call(Map<String, dynamic> payload) {
    return repository.createOrder(payload);
  }
}
