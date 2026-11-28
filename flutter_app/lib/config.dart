import 'package:flutter/foundation.dart';

/// Base URL of the Spring Boot backend.
/// Automatically detects platform:
///  - Web / Windows / Desktop : http://localhost:8081
///  - Android Emulator        : http://10.0.2.2:8081
///  - Real phone              : flutter run --dart-define=API_URL=http://PC_IP:8081
const _apiUrl = String.fromEnvironment("API_URL");

String get baseUrl {
  if (_apiUrl.isNotEmpty) {
    return _apiUrl;
  } else if (kIsWeb) {
    return "http://localhost:8081";
  } else if (defaultTargetPlatform == TargetPlatform.android) {
    return "http://10.0.2.2:8081";
  } else {
    return "http://localhost:8081";
  }
}
