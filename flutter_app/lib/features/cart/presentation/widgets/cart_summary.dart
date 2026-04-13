import 'package:flutter/material.dart';

class CartSummary extends StatelessWidget {
  final double total;

  const CartSummary({super.key, required this.total});

  @override
  Widget build(BuildContext context) {
    return Text('Total: \$${total.toStringAsFixed(2)}');
  }
}
