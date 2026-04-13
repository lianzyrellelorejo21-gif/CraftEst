import '../repositories/custom_bouquet_repository.dart';

class GetAvailableFlowersUsecase {
  final CustomBouquetRepository repository;

  const GetAvailableFlowersUsecase(this.repository);

  Future<List<Map<String, dynamic>>> call() => repository.getAvailableFlowers();
}
