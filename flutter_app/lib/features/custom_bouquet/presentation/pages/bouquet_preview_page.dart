import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/bouquet_calculation_provider.dart';

class BouquetPreviewPage extends ConsumerWidget {
  const BouquetPreviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = ref.watch(bouquetPriceProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Bouquet Preview')),
      body: Center(
        child: price.when(
          data: (p) => Text('Estimated Total: ₱${p['totalPrice'] ?? 0}'),
          loading: () => const CircularProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
      ),
    );
  }
}
