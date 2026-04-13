import '../repositories/custom_bouquet_repository.dart';

class CalculateBouquetPriceUsecase {
  final CustomBouquetRepository repository;

  const CalculateBouquetPriceUsecase(this.repository);

  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) {
    return repository.calculatePrice(payload);
  }
}
