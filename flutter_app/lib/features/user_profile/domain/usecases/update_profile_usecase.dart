import '../entities/profile_entity.dart';
import '../repositories/profile_repository.dart';

class UpdateProfileUsecase {
  final ProfileRepository repository;

  const UpdateProfileUsecase(this.repository);

  Future<ProfileEntity> call(Map<String, dynamic> payload) {
    return repository.updateProfile(payload);
  }
}
