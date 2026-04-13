import 'package:flutter/material.dart';

class QuantitySelector extends StatelessWidget {
  final int value;
  const QuantitySelector({super.key, required this.value});

  @override
  Widget build(BuildContext context) => Text('Qty: $value');
}
