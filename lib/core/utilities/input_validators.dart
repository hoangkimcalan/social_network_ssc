abstract final class InputValidators {
  static final RegExp _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$",
  );

  static String? email(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'Vui lòng nhập email.';
    }
    if (!_emailPattern.hasMatch(input)) {
      return 'Email không đúng định dạng.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng nhập mật khẩu.';
    }
    if (value.length < 8) {
      return 'Mật khẩu phải có ít nhất 8 ký tự.';
    }
    return null;
  }

  static String? newPassword(String? value) {
    final requiredError = loginPassword(value);
    if (requiredError != null) {
      return requiredError;
    }
    final input = value!;
    if (!RegExp(r'[A-Za-z]').hasMatch(input) ||
        !RegExp(r'[0-9]').hasMatch(input)) {
      return 'Mật khẩu phải gồm cả chữ và số.';
    }
    return null;
  }

  static String? positiveUserId(String? value) {
    final input = value?.trim() ?? '';
    final userId = int.tryParse(input);
    if (userId == null || userId <= 0) {
      return 'ID người dùng phải là số nguyên dương.';
    }
    return null;
  }
}
