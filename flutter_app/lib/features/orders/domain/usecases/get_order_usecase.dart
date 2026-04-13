import '../entities/order_entity.dart';
import '../repositories/order_repository.dart';

class GetOrderUsecase {
  final OrderRepository repository;

  const GetOrderUsecase(this.repository);

  Future<OrderEntity> call(String orderId) => repository.getOrder(orderId);
}
