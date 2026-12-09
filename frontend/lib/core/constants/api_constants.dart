import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static String get defaultBaseUrl {
    if (_envApiUrl.isNotEmpty) return _envApiUrl;
    if (kIsWeb) return 'http://localhost:3000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:3000/api';
      case TargetPlatform.iOS:
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:3000/api';
    }
  }

  static String baseServerOrigin(String apiBaseUrl) {
    return apiBaseUrl.replaceFirst(RegExp(r'/api/?$'), '');
  }

  static String resolveMediaUrl(String apiBaseUrl, String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final origin = baseServerOrigin(apiBaseUrl);
    final normalized = path.startsWith('/') ? path : '/$path';
    return '$origin$normalized';
  }
}
