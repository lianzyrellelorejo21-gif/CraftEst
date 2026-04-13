import '../repositories/order_repository.dart';

class CancelOrderUsecase {
  final OrderRepository repository;

  const CancelOrderUsecase(this.repository);

  Future<void> call(String orderId) => repository.cancelOrder(orderId);
}
