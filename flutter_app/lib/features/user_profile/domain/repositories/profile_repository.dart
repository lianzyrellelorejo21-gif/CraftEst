import '../entities/profile_entity.dart';

abstract class ProfileRepository {
  Future<ProfileEntity> getProfile();
  Future<ProfileEntity> updateProfile(Map<String, dynamic> payload);
  Future<void> addAddress(Map<String, dynamic> payload);
  Future<void> deleteAddress(String addressId);
  Future<void> changePassword(String currentPassword, String newPassword);
}
