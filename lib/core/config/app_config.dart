import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Between Us';
  static const String creator = 'by Rithik';
  static const String tagline = 'A quiet place for loud thoughts.';

  static const String _defaultCloudUrl = 'https://between-h7rj.onrender.com';
  static const String _defaultMediaUrl = 'https://vqpdujqiszpfjinvrbbg.supabase.co';

  /// Production API base URL injected at build time (with cloud fallback):
  static const String _prodApiUrl = String.fromEnvironment('PROD_API_URL');
  static const String _prodMediaUrl = String.fromEnvironment('PROD_MEDIA_URL');

  // Default backend port is 4000 for development
  static const int backendPort = 4000;

  /// Whether the app was built with a production cloud URL
  static bool get isProduction => true;

  /// Dynamic API Base URL depending on environment and target platform
  static String get apiBaseUrl {
    if (kIsWeb) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http://localhost') || origin.startsWith('http://127.0.0.1')) {
        return '$origin/api';
      }
      return '$_defaultCloudUrl/api';
    }

    final base = _prodApiUrl.isNotEmpty ? _prodApiUrl : _defaultCloudUrl;
    final clean = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    return clean.endsWith('/api') ? clean : '$clean/api';
  }

  /// Dynamic Media Base URL for resolving relative image and attachment paths
  static String get mediaBaseUrl {
    if (_prodMediaUrl.isNotEmpty) {
      return _prodMediaUrl.endsWith('/')
          ? _prodMediaUrl.substring(0, _prodMediaUrl.length - 1)
          : _prodMediaUrl;
    }
    return _defaultMediaUrl;
  }

  /// Direct APK download link for Android devices
  static String get apkDownloadUrl {
    if (kIsWeb) {
      return '${Uri.base.origin}/download/app.apk';
    }
    return 'https://between-h7rj.onrender.com/download/app.apk';
  }

  /// Builds a complete media URL handling relative paths, local /uploads paths, absolute URLs, and cloud keys
  static String buildMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    // Local fallback uploads are served by the Express backend on Render, NOT Supabase
    if (cleanPath.startsWith('/uploads/')) {
      if (kIsWeb) {
        final origin = Uri.base.origin;
        if (origin.startsWith('http://localhost') || origin.startsWith('http://127.0.0.1')) {
          return '$origin$cleanPath';
        }
      }
      final base = _prodApiUrl.isNotEmpty ? _prodApiUrl : _defaultCloudUrl;
      final cleanBase = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      final hostBase = cleanBase.endsWith('/api')
          ? cleanBase.substring(0, cleanBase.length - 4)
          : cleanBase;
      return '$hostBase$cleanPath';
    }
    return '$mediaBaseUrl$cleanPath';
  }
}
