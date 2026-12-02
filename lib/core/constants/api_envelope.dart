import 'api_response_codes.dart';
import 'error_response.dart';

class ApiEnvelope {
  const ApiEnvelope({
    required this.code,
    required this.message,
    this.data,
  });

  final String code;
  final String message;
  final Object? data;

  bool get isSuccess => code == ApiResponseCodes.success;

  factory ApiEnvelope.fromJson(Map<String, dynamic> json) {
    return ApiEnvelope(
      code: json['code']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      data: json['data'],
    );
  }

  Map<String, dynamic> requireDataMap() {
    if (!isSuccess) {
      throw ApiException(code: code, message: message, data: data);
    }
    final value = data;
    if (value is! Map) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Dữ liệu phản hồi từ máy chủ không đúng định dạng.',
      );
    }
    return Map<String, dynamic>.from(value);
  }

  List<dynamic> requireDataList() {
    if (!isSuccess) {
      throw ApiException(code: code, message: message, data: data);
    }
    final value = data;
    if (value is! List) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Dữ liệu phản hồi từ máy chủ không đúng định dạng.',
      );
    }
    return List<dynamic>.from(value);
  }

  void requireSuccess() {
    if (!isSuccess) {
      throw ApiException(code: code, message: message, data: data);
    }
  }
}
