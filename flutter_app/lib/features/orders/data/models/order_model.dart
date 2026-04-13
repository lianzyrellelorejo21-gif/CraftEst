import 'order_item_model.dart';

class OrderModel {
  OrderModel({
    required this.id,
    required this.orderNumber,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    this.createdAt,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'];
    final items = <OrderItemModel>[];
    if (itemsRaw is List) {
      for (final e in itemsRaw) {
        if (e is Map<String, dynamic>) {
          items.add(OrderItemModel.fromJson(e));
        }
      }
    }
    return OrderModel(
      id: json['id'] as String,
      orderNumber: json['order_number'] as String? ?? '',
      totalAmount: num.tryParse(json['total_amount'].toString()) ?? 0,
      status: json['status'] as String? ?? '',
      paymentMethod: json['payment_method'] as String? ?? 'cod',
      paymentStatus: json['payment_status'] as String? ?? '',
      createdAt: json['created_at'] as String?,
      items: items,
    );
  }

  final String id;
  final String orderNumber;
  final num totalAmount;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String? createdAt;
  final List<OrderItemModel> items;
}
