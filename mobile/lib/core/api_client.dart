import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Base URL comes from `--dart-define=API_URL=...`.
/// Android emulator reaches the host's dev server at 10.0.2.2.
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8787');

/// Secure-storage key for the sign-in JWT. Sign-in writes it; [ApiClient] reads it.
const authTokenKey = 'auth_token';

/// Shared instance. Use this; do not create another Dio.
final api = ApiClient();

class ApiException implements Exception {
  const ApiException(this.message, {this.status});
  final String message;

  /// HTTP status, or null when the server was not reached.
  final int? status;

  @override
  String toString() => 'ApiException(${status ?? 'network'}): $message';
}

class ApiClient {
  ApiClient({Dio? dio, Future<String?> Function()? readToken}) : _dio = dio ?? Dio() {
    final read = readToken ?? () => const FlutterSecureStorage().read(key: authTokenKey);
    _dio.options
      ..baseUrl = apiUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..sendTimeout = const Duration(seconds: 30)
      ..receiveTimeout = const Duration(seconds: 15);
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            // Never send the token to another host.
            if (options.uri.origin == Uri.parse(apiUrl).origin) {
              final token = await read();
              if (token != null) options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          } catch (e) {
            handler.reject(
              DioException(requestOptions: options, error: e, message: 'Could not read token'),
            );
          }
        },
      ),
    );
  }

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Object? body}) => _send('POST', path, body: body);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _dio.request<Map<String, dynamic>>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return res.data ?? const {};
    } on DioException catch (e) {
      throw ApiException(
        '$method $path: ${e.message ?? e.type.name}',
        status: e.response?.statusCode,
      );
    }
  }
}
