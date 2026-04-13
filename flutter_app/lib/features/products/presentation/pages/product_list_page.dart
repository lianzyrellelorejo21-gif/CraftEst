import 'package:flutter/material.dart';

class ProductListPage extends StatelessWidget {
  const ProductListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All products')),
      body: const Center(
        child: Text('Use the Shop tab — listing mirrors home.'),
      ),
    );
  }
}
