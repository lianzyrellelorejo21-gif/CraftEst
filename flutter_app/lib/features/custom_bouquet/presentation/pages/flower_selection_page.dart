import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/flower_selection_provider.dart';

class FlowerSelectionPage extends ConsumerWidget {
  const FlowerSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flowers = ref.watch(availableFlowersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Select Flowers')),
      body: flowers.when(
        data: (data) => ListView.builder(
          itemCount: data.length,
          itemBuilder: (_, i) => ListTile(
            title: Text('${data[i]['name'] ?? 'Flower'}'),
            subtitle: Text('₱${data[i]['price_per_stem'] ?? 0} per stem'),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }
}
