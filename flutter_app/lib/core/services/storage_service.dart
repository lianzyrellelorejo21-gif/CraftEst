import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  StorageService(this._prefs);
  final SharedPreferences _prefs;

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  String? get accessToken => _prefs.getString(_kAccess);
  String? get refreshToken => _prefs.getString(_kRefresh);

  Future<void> setTokens({
    required String access,
    required String refresh,
  }) async {
    await _prefs.setString(_kAccess, access);
    await _prefs.setString(_kRefresh, refresh);
  }

  Future<void> clearTokens() async {
    await _prefs.remove(_kAccess);
    await _prefs.remove(_kRefresh);
  }
}
