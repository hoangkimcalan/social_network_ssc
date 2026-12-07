import 'package:dio/dio.dart';

import 'api_response_codes.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.httpStatus,
    this.data,
  });

  final String code;
  final String message;
  final int? httpStatus;
  final Object? data;

  bool get isAuthenticationFailure =>
      httpStatus == 401 ||
      httpStatus == 403 ||
      code == ApiResponseCodes.tokenInvalidOrExpired;

  bool get canUseCachedData =>
      code == ApiResponseCodes.connectionError ||
      code == ApiResponseCodes.databaseConnectionError ||
      (httpStatus != null && httpStatus! >= 500);

  factory ApiException.fromDio(DioException exception) {
    final response = exception.response;
    final body = response?.data;
    if (body is Map) {
      final json = Map<String, dynamic>.from(body);
      final code = json['code']?.toString() ??
          response?.statusCode?.toString() ??
          ApiResponseCodes.unknownSystemError;
      final serverMessage = json['message']?.toString();
      return ApiException(
        code: code,
        message: ApiResponseCodes.messageFor(
          code,
          fallback: serverMessage?.isNotEmpty == true ? serverMessage : null,
        ),
        httpStatus: response?.statusCode,
        data: json['data'],
      );
    }

    final isConnectionError =
        exception.type == DioExceptionType.connectionError ||
            exception.type == DioExceptionType.connectionTimeout ||
            exception.type == DioExceptionType.receiveTimeout ||
            exception.type == DioExceptionType.sendTimeout;
    return ApiException(
      code: isConnectionError
          ? ApiResponseCodes.connectionError
          : ApiResponseCodes.unknownSystemError,
      message: isConnectionError
          ? 'Không thể kết nối máy chủ. Vui lòng kiểm tra Internet.'
          : 'Đã xảy ra lỗi. Vui lòng thử lại.',
      httpStatus: response?.statusCode,
    );
  }

  @override
  String toString() => message;
}
