import 'package:flutter/material.dart';

class PriceCalculatorWidget extends StatelessWidget {
  final double total;
  const PriceCalculatorWidget({super.key, required this.total});

  @override
  Widget build(BuildContext context) =>
      Text('Total: ₱${total.toStringAsFixed(2)}');
}
