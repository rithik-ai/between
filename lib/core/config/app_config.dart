import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Between Us';
  static const String tagline = 'A quiet place for loud thoughts.';

  // Default backend port is 4000
  static const int backendPort = 4000;

  /// Dynamic base URL depending on target platform
  static String get apiBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:$backendPort/api';
    }
    if (Platform.isAndroid) {
      // 10.0.2.2 is Android emulator's alias for the host machine 127.0.0.1
      return 'http://10.0.2.2:$backendPort/api';
    }
    return 'http://localhost:$backendPort/api';
  }

  static String get mediaBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:$backendPort';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:$backendPort';
    }
    return 'http://localhost:$backendPort';
  }
}
