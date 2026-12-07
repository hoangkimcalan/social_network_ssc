class ApiResponseCodeInfo {
  const ApiResponseCodeInfo({
    required this.name,
    required this.message,
    this.aliases = const <String>[],
  });

  final String name;
  final String message;
  final List<String> aliases;
}

abstract final class ApiResponseCodes {
  static const String connectionError = 'CONNECTION_ERROR';
  static const String success = '1000';
  static const String databaseConnectionError = '1001';
  static const String missingRequiredParameter = '1002';
  static const String invalidParameterType = '1003';
  static const String invalidParameterValue = '1004';
  static const String unknownSystemError = '1005';
  static const String fileSizeExceeded = '1006';
  static const String fileUploadFailed = '1007';
  static const String mediaLimitExceeded = '1008';
  static const String accessDenied = '1009';
  static const String actionAlreadyPerformed = '1010';
  static const String contentViolatesPolicy = '1011';
  static const String storageQuotaExceeded = '1017';
  static const String storageQuotaUnavailable = '1018';

  static const String userNotVerified = '9992';
  static const String verificationCodeInvalid = '9993';
  static const String noMoreData = '9994';
  static const String userNotFound = '9995';
  static const String userAlreadyExists = '9996';
  static const String methodNotAllowed = '9997';
  static const String tokenInvalidOrExpired = '9998';
  static const String unhandledException = '9999';

  static const String questionNotFound = '2001';
  static const String questionAlreadyReviewed = '2002';
  static const String duplicateQuestionDetected = '2003';
  static const String invalidQuestionFormat = '2004';
  static const String fileContainsMalware = '2005';
  static const String reviewPermissionDenied = '2006';
  static const String questionHiddenByAuthor = '2007';
  static const String sessionNotFound = '2008';
  static const String postNotFound = '2009';

  static const String aiServiceUnavailable = '2101';
  static const String aiResponseFormatInvalid = '2102';
  static const String hallucinationDetected = '2103';
  static const String aiImageModificationNotSupported = '2104';
  static const String aiRateLimitExceeded = '2105';

  static const Map<String, ApiResponseCodeInfo> catalog =
      <String, ApiResponseCodeInfo>{
    success: ApiResponseCodeInfo(name: 'SUCCESS', message: 'Thành công'),
    databaseConnectionError: ApiResponseCodeInfo(
      name: 'DATABASE_CONNECTION_ERROR',
      message: 'Không thể kết nối cơ sở dữ liệu',
    ),
    missingRequiredParameter: ApiResponseCodeInfo(
      name: 'MISSING_REQUIRED_PARAMETER',
      message: 'Thiếu tham số bắt buộc',
    ),
    invalidParameterType: ApiResponseCodeInfo(
      name: 'INVALID_PARAMETER_TYPE',
      message: 'Kiểu tham số không hợp lệ',
    ),
    invalidParameterValue: ApiResponseCodeInfo(
      name: 'INVALID_PARAMETER_VALUE',
      message: 'Giá trị tham số không hợp lệ',
    ),
    unknownSystemError: ApiResponseCodeInfo(
      name: 'UNKNOWN_SYSTEM_ERROR',
      message: 'Lỗi hệ thống không xác định',
    ),
    fileSizeExceeded: ApiResponseCodeInfo(
      name: 'FILE_SIZE_EXCEEDED',
      message: 'Kích thước tệp quá lớn',
    ),
    fileUploadFailed: ApiResponseCodeInfo(
      name: 'FILE_UPLOAD_FAILED',
      message: 'Không thể tải tệp lên kho lưu trữ',
    ),
    mediaLimitExceeded: ApiResponseCodeInfo(
      name: 'MEDIA_LIMIT_EXCEEDED',
      message: 'Vượt quá số lượng media cho phép',
    ),
    accessDenied: ApiResponseCodeInfo(
      name: 'ACCESS_DENIED',
      message: 'Bạn không có quyền thực hiện thao tác này',
    ),
    actionAlreadyPerformed: ApiResponseCodeInfo(
      name: 'ACTION_ALREADY_PERFORMED',
      message: 'Thao tác đã được thực hiện trước đó',
    ),
    contentViolatesPolicy: ApiResponseCodeInfo(
      name: 'CONTENT_VIOLATES_POLICY',
      message: 'Nội dung vi phạm tiêu chuẩn cộng đồng',
    ),
    storageQuotaExceeded: ApiResponseCodeInfo(
      name: 'STORAGE_QUOTA_EXCEEDED',
      message: 'Tài khoản đã vượt quá dung lượng lưu trữ cho phép',
    ),
    storageQuotaUnavailable: ApiResponseCodeInfo(
      name: 'STORAGE_QUOTA_UNAVAILABLE',
      message: 'Kho lưu trữ tạm thời chưa sẵn sàng',
    ),
    userNotVerified: ApiResponseCodeInfo(
      name: 'USER_NOT_VERIFIED',
      message: 'Tài khoản chưa được xác thực',
    ),
    verificationCodeInvalid: ApiResponseCodeInfo(
      name: 'VERIFICATION_CODE_INVALID',
      message: 'Mã xác thực không đúng',
    ),
    noMoreData: ApiResponseCodeInfo(
      name: 'NO_MORE_DATA',
      message: 'Không còn dữ liệu',
    ),
    userNotFound: ApiResponseCodeInfo(
      name: 'USER_NOT_FOUND',
      aliases: <String>['USER_NOT_EXISTS'],
      message: 'Không tìm thấy người dùng',
    ),
    userAlreadyExists: ApiResponseCodeInfo(
      name: 'USER_ALREADY_EXISTS',
      message: 'Người dùng đã tồn tại',
    ),
    methodNotAllowed: ApiResponseCodeInfo(
      name: 'METHOD_NOT_ALLOWED',
      message: 'Phương thức HTTP không được hỗ trợ',
    ),
    tokenInvalidOrExpired: ApiResponseCodeInfo(
      name: 'TOKEN_INVALID_OR_EXPIRED',
      message: 'Phiên đăng nhập đã hết hạn',
    ),
    unhandledException: ApiResponseCodeInfo(
      name: 'UNHANDLED_EXCEPTION',
      message: 'Đã xảy ra lỗi chưa được xử lý',
    ),
    questionNotFound: ApiResponseCodeInfo(
      name: 'QUESTION_NOT_FOUND',
      message: 'Không tìm thấy câu hỏi',
    ),
    questionAlreadyReviewed: ApiResponseCodeInfo(
      name: 'QUESTION_ALREADY_REVIEWED',
      message: 'Câu hỏi đã được giảng viên duyệt',
    ),
    duplicateQuestionDetected: ApiResponseCodeInfo(
      name: 'DUPLICATE_QUESTION_DETECTED',
      message: 'Phát hiện câu hỏi trùng lặp',
    ),
    invalidQuestionFormat: ApiResponseCodeInfo(
      name: 'INVALID_QUESTION_FORMAT',
      message: 'Định dạng câu hỏi không hợp lệ',
    ),
    fileContainsMalware: ApiResponseCodeInfo(
      name: 'FILE_CONTAINS_MALWARE',
      message: 'Tệp tải lên chứa mã độc',
    ),
    reviewPermissionDenied: ApiResponseCodeInfo(
      name: 'REVIEW_PERMISSION_DENIED',
      message: 'Bạn không có quyền duyệt câu hỏi',
    ),
    questionHiddenByAuthor: ApiResponseCodeInfo(
      name: 'QUESTION_HIDDEN_BY_AUTHOR',
      message: 'Câu hỏi đã bị tác giả ẩn hoặc xóa',
    ),
    sessionNotFound: ApiResponseCodeInfo(
      name: 'SESSION_NOT_FOUND',
      message: 'Không tìm thấy phiên đề xuất câu hỏi',
    ),
    postNotFound: ApiResponseCodeInfo(
      name: 'POST_NOT_FOUND',
      message: 'Không tìm thấy bài đăng',
    ),
    aiServiceUnavailable: ApiResponseCodeInfo(
      name: 'AI_SERVICE_UNAVAILABLE',
      message: 'Dịch vụ AI đang không khả dụng',
    ),
    aiResponseFormatInvalid: ApiResponseCodeInfo(
      name: 'AI_RESPONSE_FORMAT_INVALID',
      message: 'Phản hồi từ AI không đúng định dạng',
    ),
    hallucinationDetected: ApiResponseCodeInfo(
      name: 'HALLUCINATION_DETECTED',
      message: 'Phát hiện nội dung có nguy cơ ảo giác AI',
    ),
    aiImageModificationNotSupported: ApiResponseCodeInfo(
      name: 'AI_IMAGE_MODIFICATION_NOT_SUPPORTED',
      message: 'AI không hỗ trợ chỉnh sửa hình ảnh hoặc biểu đồ',
    ),
    aiRateLimitExceeded: ApiResponseCodeInfo(
      name: 'AI_RATE_LIMIT_EXCEEDED',
      message: 'Bạn đã gửi quá nhiều yêu cầu tới AI',
    ),
  };

  static String messageFor(String? code, {String? fallback}) {
    return catalog[code]?.message ??
        fallback ??
        'Đã xảy ra lỗi. Vui lòng thử lại.';
  }
}
