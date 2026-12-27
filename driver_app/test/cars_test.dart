import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/money.dart';
import 'package:switch_driver/session.dart';

import 'fake_backend.dart';

Future<void> openLoanTab(WidgetTester tester) async {
  await tester.tap(find.text('Loan'));
  await tester.pumpAndSettle();
}

void main() {
  test('prices are easy to read', () {
    expect(formatDollars('24500.50'), r'$24,500.50');
    expect(formatDollars('20000.00'), r'$20,000');
    expect(formatDollars('999.99'), r'$999.99');
    expect(formatDollars('1234567'), r'$1,234,567');
  });

  testWidgets('the driver picks a brand, then a car, then sees its details', (
    tester,
  ) async {
    await openApp(tester, savedToken: 'good-token');
    await openLoanTab(tester);

    // "BYD" and "byd" are one brand.
    expect(find.text('BYD'), findsOneWidget);
    expect(find.text(r'2 cars · from $9,999.50'), findsOneWidget);
    expect(find.text('Wuling'), findsOneWidget);
    expect(find.text(r'1 car · from $14,900'), findsOneWidget);

    await tester.tap(find.text('BYD'));
    await tester.pumpAndSettle();
    expect(find.text('Seagull 2025'), findsOneWidget);
    expect(find.text(r'$9,999.50 · 305 km'), findsOneWidget);
    expect(find.text('Dolphin 2026'), findsOneWidget);
    expect(find.text('Bingo 2025'), findsNothing);

    await tester.tap(find.text('Seagull 2025'));
    await tester.pumpAndSettle();
    expect(find.text('BYD Seagull'), findsOneWidget);
    expect(find.text(r'$9,999.50'), findsOneWidget);
    expect(find.text('2025 · up to 305 km on a full battery'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Wuling'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('a message is shown when there are no cars', (tester) async {
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) async => request.url.path == '/driver/cars'
          ? http.Response('[]', 200)
          : await backend(request),
    );
    await openLoanTab(tester);

    expect(find.text('No cars yet. Check back soon.'), findsOneWidget);
  });

  testWidgets('without internet the driver can try again', (tester) async {
    var online = false;
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) => request.url.path == '/driver/cars' && !online
          ? throw http.ClientException('offline')
          : backend(request),
    );
    await openLoanTab(tester);
    expect(find.text(unreachableMessage), findsOneWidget);

    online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('BYD'), findsOneWidget);
  });

  testWidgets('a login that stopped working goes back to the login screen', (
    tester,
  ) async {
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) async => request.url.path == '/driver/cars'
          ? http.Response('{}', 401)
          : await backend(request),
    );
    await openLoanTab(tester);

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(await storage.read(key: 'token'), isNull);
  });
}
