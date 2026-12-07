import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/constants/api_response_codes.dart';
import 'package:socialnetwork/core/constants/error_response.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/auth/model/auth_session.dart';
import 'package:socialnetwork/modules/auth/repository/auth_repository.dart';
import 'package:socialnetwork/modules/post/model/post_models.dart';
import 'package:socialnetwork/modules/post/repository/post_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restores a native session from secure cache while offline', () async {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    const secureStorage = FlutterSecureStorage();
    final tokenStorage = TokenStorage(secureStorage);
    await tokenStorage.saveTokens(
      accessToken: 'cached-access',
      refreshToken: 'cached-refresh',
    );
    await tokenStorage.saveSessionProfile(
      _session().toSessionProfileJson(),
    );
    final apiClient = _OfflineApiClient(tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    final restored = await repository.restoreSession();

    expect(apiClient.lastPath, ApiPaths.currentUser);
    expect(restored?.userId, 69);
    expect(restored?.role, 'STUDENT');
    expect(restored?.accessToken, 'cached-access');
    await apiClient.close();
  });

  test('stores every loaded home post and clears it with the session',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final tokenStorage = TokenStorage(const FlutterSecureStorage());
    final apiClient = _OfflineApiClient(tokenStorage);
    final repository = PostRepository(apiClient, preferences);
    final posts = <SocialPost>[_post(1), _post(2)];

    await repository.saveCachedFeed(69, posts);
    expect(
      repository.getCachedFeed(69).map((post) => post.postId),
      <int>[1, 2],
    );

    await repository.clearCachedFeeds();
    expect(repository.getCachedFeed(69), isEmpty);
    await apiClient.close();
  });

  test('offline logout clears local tokens without waiting for the server',
      () async {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    const secureStorage = FlutterSecureStorage();
    final tokenStorage = TokenStorage(secureStorage);
    await tokenStorage.saveTokens(
      accessToken: 'offline-access',
      refreshToken: 'offline-refresh',
    );
    final apiClient = _PendingLogoutApiClient(tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    await repository.logout().timeout(const Duration(milliseconds: 250));

    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
    expect(apiClient.lastPath, ApiPaths.nativeLogout);
    expect(
      apiClient.lastHeaders?['Authorization'],
      'Bearer offline-access',
    );
    await apiClient.close();
  });
}

AuthSession _session() => const AuthSession(
      userId: 69,
      username: 'student@sis.hust.edu.vn',
      role: 'STUDENT',
      accessToken: 'access',
      refreshToken: 'refresh',
      verified: true,
      profileCompleted: true,
      tokenType: 'ACCESS',
      accountState: 'ACTIVE',
    );

SocialPost _post(int id) => SocialPost(
      postId: id,
      content: 'Bài viết $id',
      author: const PostAuthor(
        userId: 69,
        fullName: 'Sinh viên',
        role: 'STUDENT',
      ),
      media: const <PostMedia>[],
      reactCount: 0,
      commentCount: 0,
      reactedByMe: false,
      createdAt: DateTime(2026, 12, 7),
    );

class _OfflineApiClient extends ApiClient {
  _OfflineApiClient(TokenStorage tokenStorage)
      : super(tokenStorage: tokenStorage);

  String? lastPath;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    throw const ApiException(
      code: ApiResponseCodes.connectionError,
      message: 'Không có kết nối Internet.',
    );
  }
}

class _PendingLogoutApiClient extends ApiClient {
  _PendingLogoutApiClient(TokenStorage tokenStorage)
      : super(tokenStorage: tokenStorage);

  String? lastPath;
  Map<String, dynamic>? lastHeaders;

  @override
  Future<Map<String, dynamic>> postWithAccessToken(
    String path, {
    required String accessToken,
    Object? data,
  }) {
    lastPath = path;
    lastHeaders = <String, dynamic>{
      'Authorization': 'Bearer $accessToken',
    };
    return Completer<Map<String, dynamic>>().future;
  }
}
