import 'package:flutter_riverpod/flutter_riverpod.dart';

final categoryListProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return [];
});
