import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BouquetBuilderPage extends StatelessWidget {
  const BouquetBuilderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bouquet Builder')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => context.push('/bouquet/selection'),
          child: const Text('Start Building'),
        ),
      ),
    );
  }
}
