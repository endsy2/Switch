import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';

const unreachableMessage =
    "Can't reach Switch. Check your internet and try again.";

enum SessionStatus { loading, loggedOut, loggedIn, unreachable }

/// Knows whether a driver is logged in, and keeps their token on the phone.
class Session extends ChangeNotifier {
  Session({required this._api});

  static const _tokenKey = 'token';

  final Api _api;
  final _storage = const FlutterSecureStorage();

  SessionStatus _status = .loading;
  SessionStatus get status => _status;

  Driver? _driver;
  Driver? get driver => _driver;

  /// Runs when the app opens: uses the saved token, if it still works.
  Future<void> restore() async {
    _change(.loading);
    final token = await _storage.read(key: _tokenKey);
    if (token == null) return _change(.loggedOut);
    try {
      _change(.loggedIn, await _api.me(token));
    } on ApiException catch (error) {
      if (error.statusCode != 401) return _change(.unreachable);
      await _storage.delete(key: _tokenKey);
      _change(.loggedOut);
    } on Exception {
      _change(.unreachable);
    }
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> login(String phone, String password) async {
    try {
      final token = await _api.login(phone, password);
      final driver = await _api.me(token);
      await _storage.write(key: _tokenKey, value: token);
      _change(.loggedIn, driver);
      return null;
    } on ApiException catch (error) {
      return switch (error.statusCode) {
        401 => 'Wrong phone number or password.',
        422 => 'Enter a valid Cambodian phone number.',
        429 => 'Too many attempts. Try again in 15 minutes.',
        _ => unreachableMessage,
      };
    } on Exception {
      return unreachableMessage;
    }
  }

  Future<void> logout() async {
    final token = await _storage.read(key: _tokenKey);
    await _storage.delete(key: _tokenKey);
    _change(.loggedOut);
    if (token == null) return;
    try {
      await _api.logout(token);
    } on Exception {
      // No internet: the token is already gone from this phone, and it expires.
    }
  }

  void _change(SessionStatus status, [Driver? driver]) {
    _status = status;
    _driver = driver;
    notifyListeners();
  }
}
