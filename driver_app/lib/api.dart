import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where the backend is. For testing, change it with --dart-define=API_URL=...
const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://switch-api.komnottra.org',
);

/// The backend answered, but refused the request.
class ApiException implements Exception {
  const ApiException(this.statusCode);

  final int statusCode;
}

class Driver {
  const Driver({required this.fullName, required this.phone});

  factory Driver.fromJson(Map<String, dynamic> json) => Driver(
    fullName: json['full_name'] as String,
    phone: json['phone'] as String,
  );

  final String fullName;
  final String phone;
}

/// The only place in the app that calls the backend.
class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Returns the login token.
  Future<String> login(String phone, String password) async {
    final body = await _send(
      'POST',
      '/driver/login',
      body: {'phone': phone, 'password': password},
    );
    return body['token'] as String;
  }

  Future<Driver> me(String token) async =>
      Driver.fromJson(await _send('GET', '/driver/me', token: token));

  Future<void> logout(String token) =>
      _send('POST', '/driver/logout', token: token);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async {
    // resolve() lets the browser version use a short address like /api.
    final request = http.Request(method, Uri.base.resolve('$_apiUrl$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode >= 400) throw ApiException(response.statusCode);
    if (response.bodyBytes.isEmpty) return const {};
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }
}
