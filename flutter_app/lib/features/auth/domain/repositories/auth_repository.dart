import '../entities/user_entity.dart';

abstract class AuthRepositoryContract {
  Future<UserEntity?> currentUser();
}
