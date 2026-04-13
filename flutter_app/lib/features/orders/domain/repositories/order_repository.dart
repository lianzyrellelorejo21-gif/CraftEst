import '../entities/order_entity.dart';

abstract class OrderRepository {
  Future<OrderEntity> createOrder(Map<String, dynamic> payload);
  Future<OrderEntity> getOrder(String orderId);
  Future<List<OrderEntity>> getOrders();
  Future<void> cancelOrder(String orderId);
  Future<Map<String, dynamic>> trackOrder(String orderId);
}
