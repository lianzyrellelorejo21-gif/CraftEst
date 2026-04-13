import '../datasources/remote_profile_datasource.dart';

class ProfileRepository {
  final RemoteProfileDatasource datasource;

  const ProfileRepository(this.datasource);

  Future<Map<String, dynamic>> getProfile() => datasource.getProfile();
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) {
    return datasource.updateProfile(payload);
  }
}
