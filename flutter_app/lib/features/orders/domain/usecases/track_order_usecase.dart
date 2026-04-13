import '../repositories/order_repository.dart';

class TrackOrderUsecase {
  final OrderRepository repository;

  const TrackOrderUsecase(this.repository);

  Future<Map<String, dynamic>> call(String orderId) =>
      repository.trackOrder(orderId);
}
