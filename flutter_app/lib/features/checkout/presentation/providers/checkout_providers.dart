import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../../data/datasources/remote_address_datasource.dart';
import '../../data/models/delivery_address_model.dart';

final addressDatasourceProvider = Provider<RemoteAddressDatasource>(
  (ref) => RemoteAddressDatasource(ref.watch(dioProvider)),
);

final addressesProvider = FutureProvider<List<DeliveryAddressModel>>((
  ref,
) async {
  final ds = ref.watch(addressDatasourceProvider);
  return ds.fetchAddresses();
});
