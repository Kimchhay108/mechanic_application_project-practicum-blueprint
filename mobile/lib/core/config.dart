import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String googleMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const String mapTilerApiKey =
      String.fromEnvironment('MAPTILER_API_KEY');

  static bool get hasGoogleMapsKey =>
      googleMapsApiKey.isNotEmpty &&
      googleMapsApiKey != 'YOUR_GOOGLE_MAPS_API_KEY';

  static bool get hasMapTilerKey =>
      mapTilerApiKey.isNotEmpty &&
      mapTilerApiKey != 'YOUR_MAPTILER_API_KEY';

  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }

  static const Duration requestTimeout = Duration(seconds: 10);
}
