abstract final class DateTimeFormatter {
  static String short(DateTime? value) {
    if (value == null) {
      return '';
    }
    final local = value.toLocal();
    return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)} '
        '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year}';
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
