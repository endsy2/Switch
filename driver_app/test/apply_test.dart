import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';

import 'fake_backend.dart';

const sentMessage =
    'Your application was sent to ABA BANK.\nThey will look at it and decide.';

/// The normal pretend backend, but it answers applications with [status], and
/// remembers what it was asked.
class ApplyBackend {
  ApplyBackend({this.status = 201});

  int status;
  bool online = true;
  final applications = <Object?>[];
  int timesLoansLoaded = 0;

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    switch (request.url.path) {
      case '/driver/loan-applications' when request.method == 'POST':
        applications.add(jsonDecode(request.body));
        return http.Response('{}', status);
      case '/driver/loan-offers':
        timesLoansLoaded++;
    }
    return backend(request);
  }
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openApplyPage(WidgetTester tester, ApplyBackend server) =>
    openApplyPageWith(tester, server.call);

/// Opens the Apply page for the first bank.
Future<void> openApplyPageWith(
  WidgetTester tester,
  MockClientHandler handler,
) async {
  await openApp(tester, savedToken: 'good-token', handler: handler);
  await tapOn(tester, find.text('Loan'));
  await tester.scrollUntilVisible(
    find.text('BYD'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tapOn(tester, find.text('BYD'));
  await tapOn(tester, find.text('Seagull 2025'));
  await tapOn(tester, find.widgetWithText(FilledButton, 'Apply').first);
}

Future<void> send(WidgetTester tester) =>
    tapOn(tester, find.text('Send application'));

void main() {
  testWidgets('the driver checks the loan and sends it', (tester) async {
    final server = ApplyBackend();
    await openApplyPage(tester, server);

    expect(find.text('Apply to ABA BANK'), findsOneWidget);
    expect(find.text(r'$12,500'), findsOneWidget);
    expect(find.text('Deposit (20%)'), findsOneWidget);
    expect(find.text(r'$10,000'), findsOneWidget);
    expect(find.text(r'$251/month'), findsOneWidget);
    // Nothing to type.
    expect(find.byType(TextField), findsNothing);

    await tapOn(tester, find.byType(Checkbox));
    await send(tester);

    expect(server.applications, [
      {
        'car_id': 'seagull-id',
        'loan_product_id': 'aba-loan-id',
        'deposit_percent': 20,
        'months': 48,
        'payment_per_month': 251,
        'agreed': true,
      },
    ]);
    expect(find.text(sentMessage), findsOneWidget);

    await tapOn(tester, find.text('Done'));
    expect(find.text('Compare loans'), findsOneWidget);
    // Loaded again, in case the bank changed something.
    expect(server.timesLoansLoaded, 2);
  });

  testWidgets('nothing is sent without agreeing', (tester) async {
    final server = ApplyBackend();
    await openApplyPage(tester, server);
    await send(tester);

    expect(find.text('Tick the box to agree before sending.'), findsOneWidget);
    expect(server.applications, isEmpty);

    // The button isn't stuck.
    await tapOn(tester, find.byType(Checkbox));
    await send(tester);
    expect(find.text(sentMessage), findsOneWidget);
  });

  for (final (status, message) in [
    (400, 'A document is missing. Add it and send again.'),
    (404, 'This loan has changed. Go back and look at it again.'),
    (412, 'This loan has changed. Go back and look at it again.'),
    (
      409,
      'You already applied for this loan. Look in Me, under My applications.',
    ),
    (500, unreachableMessage),
  ]) {
    testWidgets('a clear message when the backend answers $status', (
      tester,
    ) async {
      await openApplyPage(tester, ApplyBackend(status: status));
      await tapOn(tester, find.byType(Checkbox));
      await send(tester);

      expect(find.text(message), findsOneWidget);
      expect(find.text(sentMessage), findsNothing);
    });
  }

  testWidgets('without internet the driver can send it again', (tester) async {
    final server = ApplyBackend();
    await openApplyPage(tester, server);
    await tapOn(tester, find.byType(Checkbox));
    server.online = false;
    await send(tester);
    expect(find.text(unreachableMessage), findsOneWidget);

    server.online = true;
    await send(tester);
    expect(find.text(sentMessage), findsOneWidget);
    expect(server.applications, hasLength(1));
  });

  testWidgets('a login that stopped working shows the login screen', (
    tester,
  ) async {
    await openApplyPage(tester, ApplyBackend(status: 401));
    await tapOn(tester, find.byType(Checkbox));
    await send(tester);

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(find.text('Apply to ABA BANK'), findsNothing);
  });
}
