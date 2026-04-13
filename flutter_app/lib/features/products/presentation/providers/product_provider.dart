import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../../data/datasources/remote_product_datasource.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(RemoteProductDatasource(ref.watch(dioProvider))),
);

final productsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getProducts();
});

final productDetailProvider = FutureProvider.family<ProductModel, String>((
  ref,
  id,
) async {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getProduct(id);
});
