import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Between Us';
  static const String creator = 'by Rithik';
  static const String tagline = 'A quiet place for loud thoughts.';

  /// Optional production API base URL injected at build time:
  /// e.g. flutter build apk --release --dart-define=PROD_API_URL=https://api.between.sanctuary
  static const String _prodApiUrl = String.fromEnvironment('PROD_API_URL');
  static const String _prodMediaUrl = String.fromEnvironment('PROD_MEDIA_URL');

  // Default backend port is 4000 for development
  static const int backendPort = 4000;

  // Mac's WiFi IP for local development testing on physical Android devices
  static const String _macLanIp = '10.245.139.38';

  /// Whether the app was built with a production cloud URL
  static bool get isProduction => _prodApiUrl.isNotEmpty;

  /// Dynamic API Base URL depending on environment and target platform
  static String get apiBaseUrl {
    if (_prodApiUrl.isNotEmpty) {
      final clean = _prodApiUrl.endsWith('/')
          ? _prodApiUrl.substring(0, _prodApiUrl.length - 1)
          : _prodApiUrl;
      return clean.endsWith('/api') ? clean : '$clean/api';
    }
    if (kIsWeb) {
      // In web browser, communicate with same host origin
      final origin = Uri.base.origin;
      return '$origin/api';
    }
    if (Platform.isAndroid) {
      return 'http://$_macLanIp:$backendPort/api';
    }
    return 'http://localhost:$backendPort/api';
  }

  /// Dynamic Media Base URL for resolving relative image and attachment paths
  static String get mediaBaseUrl {
    if (_prodMediaUrl.isNotEmpty) {
      return _prodMediaUrl.endsWith('/')
          ? _prodMediaUrl.substring(0, _prodMediaUrl.length - 1)
          : _prodMediaUrl;
    }
    if (_prodApiUrl.isNotEmpty) {
      final uri = Uri.parse(_prodApiUrl);
      final portSuffix = uri.hasPort ? ':${uri.port}' : '';
      return '${uri.scheme}://${uri.host}$portSuffix';
    }
    if (kIsWeb) {
      return Uri.base.origin;
    }
    if (Platform.isAndroid) {
      return 'http://$_macLanIp:$backendPort';
    }
    return 'http://localhost:$backendPort';
  }

  /// Direct APK download link for Android devices
  static String get apkDownloadUrl {
    if (kIsWeb) {
      return '${Uri.base.origin}/download/app.apk';
    }
    return 'https://between-h7rj.onrender.com/download/app.apk';
  }

  /// Builds a complete media URL handling relative paths, absolute URLs, and cloud object keys
  static String buildMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$mediaBaseUrl$cleanPath';
  }
}
