import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _keyAccess = 'access_token';
  static const _keyRefresh = 'refresh_token';
  static const _roleKey = 'user_role';
  static final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _storage.write(key: _keyAccess, value: accessToken);
    
    if (refreshToken != null) {
      await _storage.write(key: _keyRefresh, value: refreshToken);
    }

  }

  static Future<String?> getAccessToken() async {
    final token = await _storage.read(key: "access_token");
    
    return token;
  }
  static Future<String?> getRefreshToken() => _storage.read(key: _keyRefresh);

  static Future<void> clear() async {
    await _storage.delete(key: _keyAccess);
    await _storage.delete(key: _keyRefresh);
  }

  static Future<void> saveUserRole(String role) async {
    await _storage.write(key: _roleKey, value: role);
  }

  static Future<String?> getUserRole() async {
    return await _storage.read(key: _roleKey);
  }
}
