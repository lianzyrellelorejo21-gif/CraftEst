import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';

final availableFlowersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/flowers');
  final list = res.data?['data'] as List? ?? const [];
  return list.cast<Map<String, dynamic>>();
});
