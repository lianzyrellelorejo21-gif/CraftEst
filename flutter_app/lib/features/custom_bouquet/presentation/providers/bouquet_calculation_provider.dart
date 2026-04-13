import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import 'custom_bouquet_provider.dart';

final bouquetPriceProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  final flowers = ref.watch(selectedFlowersProvider);
  final config = ref.watch(bouquetConfigProvider);
  if (flowers.isEmpty) return const {'totalPrice': 0};
  final payload = {
    'arrangement_style': config['arrangement_style'],
    'vase_type': config['vase_type'],
    'wrapping_type': config['wrapping_type'],
    'items': flowers,
    'add_ons': const [],
  };
  final res = await dio.post<Map<String, dynamic>>(
    '/custom-bouquets/price-calc',
    data: payload,
  );
  return res.data ?? const {'totalPrice': 0};
});
