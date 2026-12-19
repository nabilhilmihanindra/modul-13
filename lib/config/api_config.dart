import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api',
  );

  static const String imageBaseUrl = kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000';
}
