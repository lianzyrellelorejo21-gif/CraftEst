import '../datasources/remote_bouquet_datasource.dart';

class CustomBouquetRepository {
  final RemoteBouquetDatasource remote;

  const CustomBouquetRepository(this.remote);

  Future<List<Map<String, dynamic>>> getAvailableFlowers() =>
      remote.getAvailableFlowers();

  Future<Map<String, dynamic>> calculatePrice(Map<String, dynamic> payload) {
    return remote.calculatePrice(payload);
  }
}
