import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';

const unreachableMessage =
    "Can't reach Switch. Check your internet and try again.";

enum SessionStatus { loading, loggedOut, loggedIn, unreachable }

/// Knows whether a driver is logged in, and keeps their token on the phone.
class Session extends ChangeNotifier {
  Session({required this.api});

  static const _tokenKey = 'token';

  final Api api;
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
      _change(.loggedIn, await api.me(token));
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
      final token = await api.login(phone, password);
      final driver = await api.me(token);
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
      await api.logout(token);
    } on Exception {
      // No internet: the token is already gone from this phone, and it expires.
    }
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> saveDriving(String fuelPerDay, int kmPerDay) async {
    try {
      final driver = await call(
        (token) => api.saveDriving(token, fuelPerDay, kmPerDay),
      );
      // They may have logged out while this was saving.
      if (_status == .loggedIn) _change(.loggedIn, driver);
      return null;
    } on ApiException catch (error) {
      return error.statusCode == 422
          ? 'Check the two numbers and try again.'
          : unreachableMessage;
    } on Exception {
      return unreachableMessage;
    }
  }

  /// Calls the backend as the logged in driver, like `call(api.cars)`.
  /// If the login no longer works, this also goes back to the login screen.
  Future<T> call<T>(Future<T> Function(String token) request) async {
    try {
      return await request(await _storage.read(key: _tokenKey) ?? '');
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _storage.delete(key: _tokenKey);
        _change(.loggedOut);
      }
      rethrow;
    }
  }

  void _change(SessionStatus status, [Driver? driver]) {
    _status = status;
    _driver = driver;
    notifyListeners();
  }
}
