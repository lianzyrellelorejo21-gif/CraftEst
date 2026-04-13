import '../repositories/custom_bouquet_repository.dart';

class CreateCustomBouquetUsecase {
  final CustomBouquetRepository repository;

  const CreateCustomBouquetUsecase(this.repository);

  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) {
    return repository.calculatePrice(payload);
  }
}
