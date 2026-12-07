import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../utilities/client_platform.dart';
import '../utilities/dio_cookie_adapter_stub.dart'
    if (dart.library.html) '../utilities/dio_cookie_adapter_web.dart';
import '../utilities/token_storage.dart';
import 'api_envelope.dart';
import 'api_paths.dart';
import 'api_response_codes.dart';
import 'app_constants.dart';
import 'error_response.dart';

class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    Dio? dio,
  })  : _tokenStorage = tokenStorage,
        _dio = dio ?? Dio(_baseOptions()),
        _refreshDio = Dio(_baseOptions()) {
    configureDioCookies(_dio);
    configureDioCookies(_refreshDio);
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  static const String _requiresAuthKey = 'requires_auth';
  static const String _hasRetriedKey = 'has_retried_after_refresh';
  static const String _requestAccessTokenKey = 'request_access_token';

  final TokenStorage _tokenStorage;
  final Dio _dio;
  final Dio _refreshDio;
  final StreamController<void> _sessionExpiredController =
      StreamController<void>.broadcast();

  Future<String>? _refreshingAccessToken;

  Stream<void> get sessionExpired => _sessionExpiredController.stream;

  static BaseOptions _baseOptions() {
    return BaseOptions(
      baseUrl: ApiPaths.baseUrl,
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      sendTimeout: AppConstants.sendTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: const <String, String>{'Accept': Headers.jsonContentType},
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _request(
      () => _dio.get<Object?>(
        path,
        queryParameters: queryParameters,
        options: Options(extra: <String, dynamic>{
          _requiresAuthKey: requiresAuth,
        }),
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType,
    bool requiresAuth = true,
  }) {
    return _request(
      () => _dio.post<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(
          contentType: contentType,
          extra: <String, dynamic>{
            _requiresAuthKey: requiresAuth,
          },
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> postWithAccessToken(
    String path, {
    required String accessToken,
    Object? data,
  }) {
    return _request(
      () => _dio.post<Object?>(
        path,
        data: data,
        options: Options(
          headers: <String, dynamic>{
            'Authorization': 'Bearer $accessToken',
          },
          extra: const <String, dynamic>{
            _requiresAuthKey: false,
          },
        ),
      ),
    );
  }

  Stream<String> postEventStream(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async* {
    try {
      final response = await _dio.post<ResponseBody>(
        path,
        data: data,
        options: Options(
          responseType: ResponseType.stream,
          headers: const <String, String>{'Accept': 'text/event-stream'},
          extra: <String, dynamic>{_requiresAuthKey: requiresAuth},
        ),
      );
      final body = response.data;
      if (body == null) {
        throw const ApiException(
          code: ApiResponseCodes.invalidParameterType,
          message: 'Máy chủ không trả về luồng dữ liệu AI.',
        );
      }
      yield* body.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) {
    return _request(
      () => _dio.put<Object?>(
        path,
        data: data,
        options: Options(extra: <String, dynamic>{
          _requiresAuthKey: requiresAuth,
        }),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) {
    return _request(
      () => _dio.delete<Object?>(
        path,
        data: data,
        options: Options(extra: <String, dynamic>{
          _requiresAuthKey: requiresAuth,
        }),
      ),
    );
  }

  Future<void> deleteNoContent(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    try {
      await _dio.delete<Object?>(
        path,
        data: data,
        options: Options(extra: <String, dynamic>{
          _requiresAuthKey: requiresAuth,
        }),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<String> refreshAccessToken() {
    final currentRefresh = _refreshingAccessToken;
    if (currentRefresh != null) {
      return currentRefresh;
    }

    final refreshFuture = _performRefresh().whenComplete(() {
      _refreshingAccessToken = null;
    });
    _refreshingAccessToken = refreshFuture;
    return refreshFuture;
  }

  Future<Map<String, dynamic>> _request(
    Future<Response<Object?>> Function() request,
  ) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is! Map) {
        throw const ApiException(
          code: ApiResponseCodes.invalidParameterType,
          message: 'Dữ liệu phản hồi từ máy chủ không đúng định dạng.',
        );
      }
      return Map<String, dynamic>.from(body);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final requiresAuth = options.extra[_requiresAuthKey] as bool? ?? true;
    if (requiresAuth) {
      final accessToken = await _tokenStorage.readAccessToken();
      options.extra[_requestAccessTokenKey] = accessToken;
      if (accessToken?.isNotEmpty == true) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final canRefresh = error.response?.statusCode == 401 &&
        request.extra[_requiresAuthKey] != false &&
        request.extra[_hasRetriedKey] != true &&
        request.path != ApiPaths.login &&
        request.path != ApiPaths.nativeLogin &&
        request.path != ApiPaths.refresh &&
        request.path != ApiPaths.nativeRefresh;

    if (!canRefresh) {
      handler.next(error);
      return;
    }

    try {
      final newAccessToken = await refreshAccessToken();
      request.headers['Authorization'] = 'Bearer $newAccessToken';
      request.extra[_hasRetriedKey] = true;
      final response = await _dio.fetch<Object?>(request);
      handler.resolve(response);
    } on DioException catch (refreshError) {
      if (refreshError.response?.statusCode == 401 ||
          refreshError.response?.statusCode == 403) {
        await _expireSessionFor(request);
      }
      handler.next(error);
    } on ApiException catch (refreshError) {
      if (refreshError.code == ApiResponseCodes.tokenInvalidOrExpired ||
          refreshError.httpStatus == 401 ||
          refreshError.httpStatus == 403) {
        await _expireSessionFor(request);
      }
      handler.next(error);
    }
  }

  Future<String> _performRefresh() async {
    final Response<Object?> response;
    if (ClientPlatform.isWeb) {
      response = await _refreshDio.post<Object?>(ApiPaths.refresh);
    } else {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken?.isNotEmpty != true) {
        throw const ApiException(
          code: ApiResponseCodes.tokenInvalidOrExpired,
          message: 'Phiên đăng nhập đã hết hạn.',
          httpStatus: 401,
        );
      }
      response = await _refreshDio.post<Object?>(
        ApiPaths.nativeRefresh,
        data: <String, dynamic>{'refresh_token': refreshToken},
      );
    }
    final body = response.data;
    if (body is! Map) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Dữ liệu refresh token không đúng định dạng.',
      );
    }

    final envelope = ApiEnvelope.fromJson(Map<String, dynamic>.from(body));
    final data = envelope.requireDataMap();
    final accessToken = data['access_token']?.toString() ?? '';
    final rotatedRefreshToken = data['refresh_token']?.toString() ?? '';
    if (accessToken.isEmpty ||
        (!ClientPlatform.isWeb && rotatedRefreshToken.isEmpty)) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Máy chủ không trả về đầy đủ cặp token mới.',
      );
    }

    if (ClientPlatform.isWeb) {
      await _tokenStorage.saveAccessToken(accessToken);
    } else {
      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: rotatedRefreshToken,
      );
    }
    return accessToken;
  }

  Future<void> _expireSession() async {
    await _tokenStorage.clearSession();
    if (!_sessionExpiredController.isClosed) {
      _sessionExpiredController.add(null);
    }
  }

  Future<void> _expireSessionFor(RequestOptions request) async {
    final requestAccessToken =
        request.extra[_requestAccessTokenKey]?.toString();
    final currentAccessToken = await _tokenStorage.readAccessToken();
    if (currentAccessToken?.isNotEmpty == true &&
        currentAccessToken != requestAccessToken) {
      return;
    }
    await _expireSession();
  }

  Future<void> close() async {
    await _sessionExpiredController.close();
    _dio.close(force: true);
    _refreshDio.close(force: true);
  }
}
