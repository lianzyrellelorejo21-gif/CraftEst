import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedFlowersProvider = StateProvider<List<Map<String, dynamic>>>(
  (ref) => [],
);

final bouquetConfigProvider = StateProvider<Map<String, dynamic>>(
  (ref) => const {
    'arrangement_style': 'round',
    'vase_type': null,
    'wrapping_type': null,
  },
);
