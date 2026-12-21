import 'dart:convert';

import 'package:http/http.dart' as http;

/// Base URL comes from `--dart-define=API_URL=...`.
/// Android emulator reaches the host's dev server at 10.0.2.2.
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8787');

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _client.get(Uri.parse('$apiUrl$path'));
    if (res.statusCode >= 400) throw Exception('GET $path -> ${res.statusCode}');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
