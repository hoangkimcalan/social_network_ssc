import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class TokenStorage {
  TokenStorage(this._storage);

  static const String _accessTokenKey = 'sqb_access_token';
  static const String _refreshTokenKey = 'sqb_refresh_token';
  static const String _deviceIdKey = 'sqb_device_id';

  final FlutterSecureStorage _storage;

  static String? _webAccessToken;

  Future<String?> readAccessToken() {
    if (kIsWeb) {
      return Future<String?>.value(_webAccessToken);
    }
    return _storage.read(key: _accessTokenKey);
  }

  Future<String?> readRefreshToken() {
    if (kIsWeb) {
      return Future<String?>.value();
    }
    return _storage.read(key: _refreshTokenKey);
  }

  Future<void> saveAccessToken(String accessToken) async {
    if (kIsWeb) {
      _webAccessToken = accessToken;
      return;
    }
    await _storage.write(key: _accessTokenKey, value: accessToken);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    if (kIsWeb) {
      _webAccessToken = accessToken;
      return;
    }
    await Future.wait(<Future<void>>[
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  Future<bool> hasSession() async {
    if (kIsWeb) {
      return _webAccessToken?.isNotEmpty == true;
    }
    final values = await Future.wait<String?>(<Future<String?>>[
      readAccessToken(),
      readRefreshToken(),
    ]);
    return values.every((String? value) => value?.isNotEmpty == true);
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = await _storage.read(key: _deviceIdKey);
    if (existing?.isNotEmpty == true) {
      return existing!;
    }
    final deviceId = const Uuid().v4();
    await _storage.write(key: _deviceIdKey, value: deviceId);
    return deviceId;
  }

  Future<void> clearSession() async {
    if (kIsWeb) {
      _webAccessToken = null;
      return;
    }
    await Future.wait(<Future<void>>[
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
    ]);
  }
}
