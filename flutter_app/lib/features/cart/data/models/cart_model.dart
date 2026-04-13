import 'cart_item_model.dart';

class CartModel {
  CartModel({required this.items});
  final List<CartItemModel> items;

  num get subtotal => items.fold<num>(0, (a, i) => a + i.lineTotal);
}
