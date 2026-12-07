import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/constants/api_response_codes.dart';
import '../../../core/constants/error_response.dart';
import '../../../core/utilities/client_platform.dart';
import '../../../core/utilities/token_storage.dart';
import '../model/auth_session.dart';

class AuthRepository {
  const AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Stream<void> get sessionExpired => _apiClient.sessionExpired;

  Future<AuthSession?> restoreSession() async {
    if (ClientPlatform.isWeb) {
      await _apiClient.refreshAccessToken();
    } else if (!await _tokenStorage.hasSession()) {
      return null;
    }

    final accessToken = await _tokenStorage.readAccessToken() ?? '';
    final refreshToken = await _tokenStorage.readRefreshToken() ?? '';
    if (accessToken.isEmpty ||
        (!ClientPlatform.isWeb && refreshToken.isEmpty)) {
      return null;
    }
    Map<String, dynamic> profile;
    var restoredFromNetwork = false;
    try {
      final response = await _apiClient.get(ApiPaths.currentUser);
      profile = ApiEnvelope.fromJson(response).requireDataMap();
      restoredFromNetwork = true;
    } on ApiException catch (error) {
      if (ClientPlatform.isWeb || !error.canUseCachedData) {
        rethrow;
      }
      final cachedProfile = await _tokenStorage.readSessionProfile();
      if (cachedProfile == null) rethrow;
      profile = cachedProfile;
    }
    final session = AuthSession.fromProfile(
      profile: profile,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    if (session.userId <= 0 || session.role.isEmpty) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Thông tin phiên đăng nhập không đúng định dạng.',
      );
    }
    if (restoredFromNetwork) {
      await _tokenStorage.saveSessionProfile(session.toSessionProfileJson());
    }
    return session;
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final deviceId = await _tokenStorage.getOrCreateDeviceId();
    final response = await _apiClient.post(
      ClientPlatform.isWeb ? ApiPaths.login : ApiPaths.nativeLogin,
      requiresAuth: false,
      data: <String, dynamic>{
        'email': email.trim(),
        'password': password,
        'device_id': deviceId,
        'platform': ClientPlatform.apiValue,
        'device_name': ClientPlatform.deviceName,
      },
    );
    final envelope = ApiEnvelope.fromJson(response);
    final session = AuthSession.fromJson(envelope.requireDataMap());

    if (session.requiresEmailVerification) {
      throw const ApiException(
        code: ApiResponseCodes.userNotVerified,
        message:
            'Tài khoản cần xác thực email. Chức năng OTP không nằm trong phạm vi .',
      );
    }
    if (session.accessToken.isEmpty ||
        (!ClientPlatform.isWeb && session.refreshToken.isEmpty)) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Máy chủ không trả về đầy đủ thông tin phiên đăng nhập.',
      );
    }

    if (ClientPlatform.isWeb) {
      await _tokenStorage.saveAccessToken(session.accessToken);
    } else {
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      await _tokenStorage.saveSessionProfile(session.toSessionProfileJson());
    }
    return session;
  }

  Future<void> logout() async {
    final accessToken = await _tokenStorage.readAccessToken();

    // Logout is local-first: clearing the local session must never wait for a
    // network timeout. Server revocation remains best effort in the background.
    await _tokenStorage.clearSession();

    if (accessToken == null || accessToken.isEmpty) return;
    unawaited(_revokeRemoteSession(accessToken));
  }

  Future<void> _revokeRemoteSession(String accessToken) async {
    try {
      final response = await _apiClient.postWithAccessToken(
        ClientPlatform.isWeb ? ApiPaths.logout : ApiPaths.nativeLogout,
        accessToken: accessToken,
      );
      ApiEnvelope.fromJson(response).requireSuccess();
    } on Object {
      // Offline logout is already complete locally. The server session will
      // expire naturally if this best-effort revocation cannot be delivered.
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.changePassword,
      data: <String, dynamic>{
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> refreshSession() async {
    try {
      await _apiClient.refreshAccessToken();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> clearSession() => _tokenStorage.clearSession();
}
