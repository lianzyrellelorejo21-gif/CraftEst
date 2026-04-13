import 'package:flutter/material.dart';

class AddressListItem extends StatelessWidget {
  final String label;

  const AddressListItem({super.key, required this.label});

  @override
  Widget build(BuildContext context) => ListTile(title: Text(label));
}
