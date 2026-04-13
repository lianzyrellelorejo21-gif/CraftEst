abstract class CustomBouquetRepository {
  Future<List<Map<String, dynamic>>> getAvailableFlowers();
  Future<Map<String, dynamic>> calculatePrice(Map<String, dynamic> payload);
}
