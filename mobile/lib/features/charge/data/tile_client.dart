import 'package:http/http.dart' as http;

/// HTTP client for map tiles only (flutter_map needs this type); use `api` for our own API.
///
/// When a phone moves between Wi-Fi and mobile data, open requests can hang with no error.
/// This fails a request after [stall] without any data, so the map can retry it.
/// A slow download that keeps moving is left alone.
class TileClient extends http.BaseClient {
  TileClient({http.Client? inner, this.stall = const Duration(seconds: 8)})
    : _inner = inner ?? http.Client();
  final http.Client _inner;
  final Duration stall;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await _inner.send(request).timeout(stall);
    return http.StreamedResponse(
      res.stream.timeout(stall),
      res.statusCode,
      contentLength: res.contentLength,
      request: res.request,
      headers: res.headers,
      isRedirect: res.isRedirect,
      reasonPhrase: res.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}
