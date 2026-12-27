import 'dart:async';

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

  /// Newest first. Null until they are loaded.
  List<LoanApplication>? _applications;
  List<LoanApplication>? get applications => _applications;

  /// The red number.
  int get newAnswers =>
      _applications?.where((application) => application.hasNewAnswer).length ??
      0;

  /// The waiting, approved or started application for this loan. While there is
  /// one, the driver can't apply for the same loan again.
  LoanApplication? openApplication(String loanProductId) => _applications
      ?.where(
        (application) =>
            application.loanProductId == loanProductId &&
            application.status != .refused &&
            application.status != .cancelled,
      )
      .firstOrNull;

  /// The photos of documents this driver added. Null until they are loaded.
  List<DriverDocument>? _documents;
  List<DriverDocument>? get documents => _documents;

  List<DriverDocument> photosOf(DocumentKind kind) => [
    for (final document in _documents ?? const <DriverDocument>[])
      if (document.kind == kind) document,
  ];

  /// The documents that still need a photo.
  List<DocumentKind> get missingDocuments => [
    for (final kind in DocumentKind.values)
      if (photosOf(kind).length < kind.minPhotos) kind,
  ];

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

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> addInviteCode(String code) async {
    try {
      final driver = await call((token) => api.addInviteCode(token, code));
      // They may have logged out while this was saving.
      if (_status == .loggedIn) _change(.loggedIn, driver);
      return null;
    } on ApiException catch (error) {
      // The internet can stop after the backend saved it, so look again.
      if (error.statusCode == 409) await loadDriver();
      return switch (error.statusCode) {
        400 => "You can't use your own code.",
        403 => 'Codes are only for drivers without an EV.',
        404 || 422 => "We can't find this code. Check it and try again.",
        409 => 'You already added a code.',
        _ => unreachableMessage,
      };
    } on Exception {
      return unreachableMessage;
    }
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> apply({
    required Car car,
    required LoanOffers offers,
    required LoanOffer offer,
    required int monthlyIncome,
  }) async {
    try {
      await call(
        (token) => api.apply(
          token,
          car: car,
          offers: offers,
          offer: offer,
          monthlyIncome: monthlyIncome,
        ),
      );
      // Not awaited: the driver doesn't have to wait for the button to change.
      unawaited(loadApplications());
      return null;
    } on ApiException catch (error) {
      if (error.statusCode == 409) unawaited(loadApplications());
      if (error.statusCode == 400) unawaited(loadDocuments());
      return switch (error.statusCode) {
        400 => 'A document is missing. Add it and send again.',
        404 || 412 => 'This loan has changed. Go back and look at it again.',
        409 =>
          'You already applied for this loan. Look in Me, under My '
              'applications.',
        422 => 'Check your monthly income and try again.',
        _ => unreachableMessage,
      };
    } on Exception {
      return unreachableMessage;
    }
  }

  /// Gets the driver again, because a bank can start their loan at any time.
  Future<void> loadDriver() async {
    final phone = _driver?.phone;
    try {
      final driver = await call(api.me);
      // They may have logged out while this was loading.
      if (phone == null || _driver?.phone != phone) return;
      _driver = driver;
      notifyListeners();
    } on Exception {
      // No internet: keep what the phone already knows.
    }
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> claim(DriverTask task) async {
    try {
      await call((token) => api.claim(token, task.id));
      return null;
    } on ApiException catch (error) {
      return switch (error.statusCode) {
        404 => "This task is over, so it can't be claimed anymore.",
        409 => "This task isn't finished yet.",
        _ => unreachableMessage,
      };
    } on Exception {
      return unreachableMessage;
    }
  }

  /// Gets the driver's applications again. If that doesn't work, it returns false
  /// and keeps the ones it already had.
  Future<bool> loadApplications() async {
    final phone = _driver?.phone;
    try {
      final applications = await call(api.applications);
      // They may have logged out while this was loading.
      if (phone == null || _driver?.phone != phone) return false;
      _applications = applications;
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }

  /// The driver has the list on their screen, so the red number can go away.
  Future<void> markAnswersSeen() async {
    final ids = [
      for (final application in applications ?? const <LoanApplication>[])
        if (application.hasNewAnswer) application.id,
    ];
    if (ids.isEmpty) return;
    try {
      await call((token) => api.markSeen(token, ids));
      await loadApplications();
    } on Exception {
      // The red number stays, and goes away the next time they open the list.
    }
  }

  /// Gets the driver's documents again. If that doesn't work, it returns false
  /// and keeps the ones it already had.
  Future<bool> loadDocuments() async {
    final phone = _driver?.phone;
    try {
      final documents = await call(api.documents);
      // They may have logged out while this was loading.
      if (phone == null || _driver?.phone != phone) return false;
      _documents = documents;
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> addDocument(DocumentKind kind, Uint8List photo) =>
      _changeDocuments(
        (token) => api.addDocument(token, kind, photo),
        (documents, added) => [
          for (final document in documents)
            // Only some documents can have more than one photo.
            if (document.kind != kind || kind.maxPhotos > 1) document,
          added,
        ],
      );

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> removeDocument(DriverDocument removed) => _changeDocuments(
    (token) => api.removeDocument(token, removed.id),
    (documents, _) => [
      for (final document in documents)
        if (document.id != removed.id) document,
    ],
  );

  /// Changes the backend first, and then the list on the phone.
  Future<String?> _changeDocuments<T>(
    Future<T> Function(String token) request,
    List<DriverDocument> Function(List<DriverDocument> documents, T answer)
    update,
  ) async {
    final phone = _driver?.phone;
    try {
      final answer = await call(request);
      // They may have logged out while this was saving.
      if (_documents case final documents? when _driver?.phone == phone) {
        _documents = update(documents, answer);
        notifyListeners();
      }
      return null;
    } on ApiException catch (error) {
      // The list on the phone may be old, for example after using 2 phones.
      if (error.statusCode case 404 || 409) unawaited(loadDocuments());
      return switch (error.statusCode) {
        404 => 'This photo was already removed.',
        409 => 'This document already has all its photos. Remove one first.',
        413 => 'This photo is too big. Choose one under 10 MB.',
        422 => "This photo can't be used. Try another one.",
        _ => unreachableMessage,
      };
    } on Exception {
      // The internet can stop after the backend saved it, so look again.
      unawaited(loadDocuments());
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
    // The next driver on this phone must not see them.
    if (driver == null) _applications = _documents = null;
    notifyListeners();
  }
}
