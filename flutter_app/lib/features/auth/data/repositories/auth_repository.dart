import '../../../../core/services/auth_service.dart';

class AuthRepository {
  AuthRepository(this._auth);
  final AuthService _auth;

  Future<void> login(String email, String password) =>
      _auth.login(email: email, password: password);
}
