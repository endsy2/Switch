import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';

import 'fake_backend.dart';

Future<void> logIn(WidgetTester tester, String password) async {
  await tester.enterText(find.byType(TextField).first, '012 345 678');
  await tester.enterText(find.byType(TextField).last, password);
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('logging in opens the four tabs and saves the token', (
    tester,
  ) async {
    await openApp(tester);
    await logIn(tester, 'right');

    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(await storage.read(key: 'token'), 'good-token');

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.text('ដារ៉ា Dara'), findsOneWidget);
    expect(find.text('+85512345678'), findsNothing);
  });

  testWidgets('a wrong password shows a message and saves nothing', (
    tester,
  ) async {
    await openApp(tester);
    await logIn(tester, 'wrong');

    expect(find.text('Wrong phone number or password.'), findsOneWidget);
    expect(await storage.read(key: 'token'), isNull);
  });

  testWidgets('the keyboard does not hide the Log in button', (tester) async {
    await openApp(tester);
    expect(find.text('Drive electric.\nSpend less.'), findsOneWidget);

    // A small phone, with a keyboard over the bottom half.
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.viewInsets = const FakeViewPadding(bottom: 840);
    await tester.pumpAndSettle();

    expect(find.text('Drive electric.\nSpend less.'), findsNothing);
    final button = tester.getRect(find.widgetWithText(FilledButton, 'Log in'));
    expect(button.bottom, lessThanOrEqualTo((1920 - 840) / 3));
  });

  testWidgets('empty fields are not sent', (tester) async {
    var requests = 0;
    await openApp(
      tester,
      handler: (request) {
        requests++;
        return backend(request);
      },
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your phone number and password.'), findsOneWidget);
    expect(requests, 0);
  });

  testWidgets('a saved token skips the login screen', (tester) async {
    await openApp(tester, savedToken: 'good-token');

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('an expired token is deleted and asks for a login', (
    tester,
  ) async {
    await openApp(tester, savedToken: 'old-token');

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(await storage.read(key: 'token'), isNull);
  });

  testWidgets('without internet the driver stays logged in and can retry', (
    tester,
  ) async {
    var online = false;
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) =>
          online ? backend(request) : throw http.ClientException('offline'),
    );
    expect(find.text(unreachableMessage), findsOneWidget);
    expect(await storage.read(key: 'token'), 'good-token');

    online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('logging out tells the backend and deletes the token', (
    tester,
  ) async {
    final paths = <String>[];
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) {
        paths.add(request.url.path);
        return backend(request);
      },
    );
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(paths.last, '/driver/logout');
    expect(await storage.read(key: 'token'), isNull);
  });
}
