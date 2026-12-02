import 'package:flutter/foundation.dart';

abstract final class ClientPlatform {
  static bool get isWeb => kIsWeb;

  static String get apiValue {
    if (kIsWeb) {
      return 'WEB';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'ANDROID',
      TargetPlatform.iOS => 'IOS',
      _ => 'DESKTOP',
    };
  }

  static String get deviceName => 'Flutter ${apiValue.toLowerCase()}';
}
