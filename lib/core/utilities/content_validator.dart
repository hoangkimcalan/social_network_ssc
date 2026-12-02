import 'dart:typed_data';

import '../constants/app_constants.dart';

abstract final class ContentValidator {
  static int wordCount(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  static String? text({
    required String value,
    required int maxWords,
    required String label,
    bool allowEmpty = false,
  }) {
    if (!allowEmpty && value.trim().isEmpty) {
      return '$label không được để trống.';
    }
    if (wordCount(value) > maxWords) {
      return '$label không được vượt quá $maxWords từ.';
    }
    return null;
  }

  static String? image(Uint8List bytes, String fileName) {
    if (bytes.isEmpty) return 'Tệp ảnh không có dữ liệu.';
    if (bytes.lengthInBytes > AppConstants.maxImageBytes) {
      return 'Mỗi ảnh không được vượt quá 4 MB.';
    }
    final extension = fileName.split('.').last.toLowerCase();
    if (extension == 'gif' || _isAnimated(bytes)) {
      return 'Ứng dụng không hỗ trợ ảnh động.';
    }
    const extensions = <String>{'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'};
    if (!extensions.contains(extension)) {
      return 'Định dạng ảnh không được hỗ trợ.';
    }
    return null;
  }

  static bool _isAnimated(Uint8List bytes) {
    final length = bytes.lengthInBytes < 24 ? bytes.lengthInBytes : 24;
    final signature = String.fromCharCodes(bytes.take(length));
    if (signature.startsWith('GIF87a') || signature.startsWith('GIF89a')) {
      return true;
    }
    if (signature.startsWith('RIFF') &&
        signature.contains('WEBP') &&
        _contains(bytes, 'ANIM')) {
      return true;
    }
    return signature.startsWith('\u0089PNG') && _contains(bytes, 'acTL');
  }

  static bool _contains(Uint8List bytes, String text) {
    final pattern = text.codeUnits;
    for (var i = 0; i <= bytes.lengthInBytes - pattern.length; i++) {
      var match = true;
      for (var j = 0; j < pattern.length; j++) {
        if (bytes[i + j] != pattern[j]) {
          match = false;
          break;
        }
      }
      if (match) return true;
    }
    return false;
  }
}
