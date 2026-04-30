import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  StorageService(this._secureStorage);
  final FlutterSecureStorage _secureStorage;

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  // We need to fetch tokens asynchronously now, but for synchronous access
  // in Dio interceptors, we should cache them in memory.
  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  Future<void> init() async {
    _accessToken = await _secureStorage.read(key: _kAccess);
    _refreshToken = await _secureStorage.read(key: _kRefresh);
  }

  Future<void> setTokens({
    required String access,
    required String refresh,
  }) async {
    _accessToken = access;
    _refreshToken = refresh;
    await _secureStorage.write(key: _kAccess, value: access);
    await _secureStorage.write(key: _kRefresh, value: refresh);
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await _secureStorage.delete(key: _kAccess);
    await _secureStorage.delete(key: _kRefresh);
  }
}
