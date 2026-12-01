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

  Future<bool> hasSession() => _tokenStorage.hasSession();

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final deviceId = await _tokenStorage.getOrCreateDeviceId();
    final response = await _apiClient.post(
      ApiPaths.login,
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
    if (session.accessToken.isEmpty || session.refreshToken.isEmpty) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Máy chủ không trả về đầy đủ thông tin phiên đăng nhập.',
      );
    }

    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<void> logout() async {
    try {
      final response = await _apiClient.post(ApiPaths.logout);
      ApiEnvelope.fromJson(response).requireSuccess();
    } on Object {
      // Logout phía client vẫn phải hoàn tất nếu server/mạng không khả dụng.
    } finally {
      await _tokenStorage.clearSession();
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
