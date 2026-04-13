import '../datasources/remote_order_datasource.dart';
import '../models/order_model.dart';

class OrderRepository {
  OrderRepository(this._remote);
  final RemoteOrderDatasource _remote;

  Future<List<OrderModel>> fetchOrders() => _remote.fetchOrders();

  Future<OrderModel> fetchOrder(String id) => _remote.fetchOrder(id);

  Future<OrderModel> createOrder({
    required String deliveryAddressId,
    String? deliveryDate,
    String? deliveryTimeSlot,
    String? specialInstructions,
  }) => _remote.createOrder(
    deliveryAddressId: deliveryAddressId,
    deliveryDate: deliveryDate,
    deliveryTimeSlot: deliveryTimeSlot,
    specialInstructions: specialInstructions,
  );

  Future<void> cancelOrder(String id) => _remote.cancelOrder(id);
}
