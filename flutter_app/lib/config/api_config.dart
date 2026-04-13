import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class ApiConfig {
  static const _fallbackCandidates = <String>[
    'http://127.0.0.1:3001/api',
    'http://localhost:3001/api',
    'http://127.0.0.1:3000/api',
    'http://localhost:3000/api',
  ];

  static String get baseUrl {
    final configured = dotenv.env['API_BASE_URL'];
    if (configured != null && configured.isNotEmpty) return configured;

    if (kIsWeb) {
      final host = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
      return 'http://$host:3001/api';
    }

    return 'http://127.0.0.1:3001/api';
  }

  static List<String> get fallbackBaseUrls {
    final configured = baseUrl;
    return [configured, ..._fallbackCandidates.where((u) => u != configured)];
  }
}
