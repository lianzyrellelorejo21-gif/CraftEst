import '../repositories/profile_repository.dart';

class DeleteAddressUsecase {
  final ProfileRepository repository;

  const DeleteAddressUsecase(this.repository);

  Future<void> call(String addressId) => repository.deleteAddress(addressId);
}
