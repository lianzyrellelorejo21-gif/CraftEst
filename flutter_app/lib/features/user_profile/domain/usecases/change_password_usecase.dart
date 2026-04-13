import '../repositories/profile_repository.dart';

class ChangePasswordUsecase {
  final ProfileRepository repository;

  const ChangePasswordUsecase(this.repository);

  Future<void> call(String currentPassword, String newPassword) {
    return repository.changePassword(currentPassword, newPassword);
  }
}
