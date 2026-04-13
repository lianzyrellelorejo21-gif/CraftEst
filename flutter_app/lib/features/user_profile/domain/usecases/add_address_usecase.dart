import '../repositories/profile_repository.dart';

class AddAddressUsecase {
  final ProfileRepository repository;

  const AddAddressUsecase(this.repository);

  Future<void> call(Map<String, dynamic> payload) =>
      repository.addAddress(payload);
}
