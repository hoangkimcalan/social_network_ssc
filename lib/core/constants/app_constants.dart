abstract final class AppConstants {
  static const String appName = 'SQB HUST';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);
  static const int maxImageBytes = 4 * 1024 * 1024;
  static const int maxLectureVideoBytes = 2 * 1024 * 1024 * 1024;
  static const Duration lecturePartUploadTimeout = Duration(minutes: 5);
}
