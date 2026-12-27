import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/api.dart';
import 'package:switch_driver/main.dart';
import 'package:switch_driver/session.dart';

/// Every photo a driver needs. The ID card has 2 sides.
const allDocuments = [DocumentKind.idCard, ...DocumentKind.values];

const cars = [
  {
    'id': 'seagull-id',
    'brand': 'BYD',
    'model': 'Seagull',
    'year': 2025,
    'price': '9999.50',
    'range_km': 305,
    'photo': null,
  },
  {
    'id': 'bingo-id',
    'brand': 'Wuling',
    'model': 'Bingo',
    'year': 2025,
    'price': '14900.00',
    'range_km': 333,
    'photo': null,
  },
  {
    'id': 'dolphin-id',
    'brand': 'byd',
    'model': 'Dolphin',
    'year': 2026,
    'price': '24500.00',
    'range_km': 400,
    'photo': null,
  },
];

/// The backend's answer for a $12,500 car with a 20% deposit and 48 months.
const loanOffers = {
  'price': '12500.00',
  'deposit': '2500.00',
  'loan_amount': '10000.00',
  'offers': [
    {
      'loan_product_id': 'aba-loan-id',
      'bank': 'ABA BANK',
      'name': 'EV Loan',
      'interest_rate': '9.50',
      'interest_type': 'declining',
      'payment_per_month': 251,
      'total_interest': 2059,
    },
    {
      'loan_product_id': 'another-loan-id',
      'bank': 'Another Bank',
      'name': 'Easy Loan',
      'interest_rate': '6.00',
      'interest_type': 'flat',
      'payment_per_month': 258,
      'total_interest': 2400,
    },
  ],
};

const storage = FlutterSecureStorage();

/// A pretend backend. It knows one driver, whose working token is "good-token".
Future<http.Response> backend(http.Request request) async {
  switch (request.url.path) {
    case '/driver/login':
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return body['password'] == 'right'
          ? http.Response('{"token": "good-token"}', 200)
          : http.Response('{}', 401);
    case '/driver/me':
      if (request.headers['Authorization'] != 'Bearer good-token') {
        return http.Response('{}', 401);
      }
      const driver = {
        'full_name': 'ដារ៉ា Dara',
        'phone': '+85512345678',
        'has_ev': false,
        // Without these, the app opens the onboarding.
        'fuel_per_day': '12.00',
        'km_per_day': 120,
      };
      return http.Response.bytes(utf8.encode(jsonEncode(driver)), 200);
    case '/driver/cars':
      if (request.headers['Authorization'] != 'Bearer good-token') {
        return http.Response('{}', 401);
      }
      return http.Response(jsonEncode(cars), 200);
    case '/driver/loan-offers':
      return http.Response(jsonEncode(loanOffers), 200);
    case '/driver/loan-applications':
      return http.Response('[]', 200);
    case '/driver/documents':
      // This driver already added all of them.
      final documents = [
        for (final (index, kind) in allDocuments.indexed)
          {'id': 'photo-$index', 'kind': kind.backendName},
      ];
      return http.Response(jsonEncode(documents), 200);
    case '/driver/logout':
      return http.Response('', 204);
  }
  return http.Response('{}', 404);
}

Future<void> openApp(
  WidgetTester tester, {
  String? savedToken,
  MockClientHandler handler = backend,
}) async {
  // The size of a normal phone.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  FlutterSecureStorage.setMockInitialValues({'token': ?savedToken});
  final session = Session(api: Api(client: MockClient(handler)));
  await tester.pumpWidget(SwitchApp(session: session));
  await session.restore();
  await tester.pumpAndSettle();
}
