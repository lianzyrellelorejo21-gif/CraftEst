import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/utils/jwt_parser.dart';

final sessionProvider = NotifierProvider<SessionNotifier, bool>(
  SessionNotifier.new,
);

class SessionNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(storageServiceProvider).accessToken != null;

  Future<void> signIn(String email, String password) async {
    await ref.read(authServiceProvider).login(email: email, password: password);
    state = true;
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String phone,
    required String firstName,
    required String lastName,
  }) async {
    await ref
        .read(authServiceProvider)
        .register(
          email: email,
          password: password,
          phoneNumber: phone,
          firstName: firstName,
          lastName: lastName,
        );
    state = true;
  }

  Future<void> signOut() async {
    await ref.read(authServiceProvider).logout();
    state = false;
  }
}

final userRoleProvider = Provider<String?>((ref) {
  ref.watch(sessionProvider);
  final token = ref.read(storageServiceProvider).accessToken;
  return extractRoleFromJwt(token);
});
