import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/money_row.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'applications_test.dart' show ApplicationsBackend, application;
import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';
import 'meetings_test.dart' show FakeLauncher, branch;

Map<String, Object?> startedLoan({
  String id = '1',
  String bank = 'ABA BANK',
  Map<String, Object?>? place = branch,
}) => application(
  id,
  status: 'started',
  bank: bank,
  meetingAt: place == null ? null : '2026-12-26T02:00:00Z',
  branch: place,
  // Already 27 December in Cambodia.
  closedAt: '2026-12-26T18:00:00Z',
);

/// The applications backend, for a driver with an EV.
class EvBackend extends ApplicationsBackend {
  EvBackend(super.applications);

  bool carsLoggedOut = false;

  @override
  Future<http.Response> call(http.Request request) async {
    if (online && request.url.path == '/driver/me') {
      return http.Response(
        jsonEncode({
          'full_name': 'Dara',
          'phone': '+85512345678',
          'has_ev': true,
          'fuel_per_day': '12.00',
          'km_per_day': 120,
        }),
        200,
      );
    }
    if (carsLoggedOut && request.url.path == '/driver/cars') {
      return http.Response('{}', 401);
    }
    return super.call(request);
  }
}

Future<void> openLoanTab(
  WidgetTester tester,
  ApplicationsBackend server,
) async {
  await openApp(tester, savedToken: 'good-token', handler: server.call);
  await tapOn(tester, find.text('Loan'));
}

void main() {
  testWidgets('a started loan replaces the cars', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    await openLoanTab(tester, EvBackend([startedLoan()]));

    expect(find.text('My loan'), findsOneWidget);
    expect(find.text('BYD Seagull 2025\nABA BANK'), findsOneWidget);
    expect(find.text(r'About $251/month'), findsOneWidget);
    for (final (label, amount) in [
      ('Loan', r'$10,000'),
      ('Deposit', r'$2,500'),
      ('Started', '27 Dec 2026'),
      ('Length', '48 months'),
    ]) {
      final row = find.widgetWithText(MoneyRow, label);
      expect(tester.widget<MoneyRow>(row).amount, amount);
    }
    expect(
      find.text('Interest: 9.5% a year on what you still owe (declining)'),
      findsOneWidget,
    );
    expect(find.text('Wuling'), findsNothing);

    await tapOn(tester, find.text('Call the bank'));
    expect(launcher.opened, ['tel:+85523123456']);
  });

  testWidgets('the cars are still one tap away', (tester) async {
    await openLoanTab(tester, EvBackend([startedLoan()]));
    await tapOn(tester, find.text('See other EVs'));
    expect(find.widgetWithText(AppBar, 'Other EVs'), findsOneWidget);
    expect(find.text('BYD'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('My loan'), findsOneWidget);
  });

  testWidgets('two loans, one without a branch', (tester) async {
    await openLoanTab(
      tester,
      EvBackend([
        startedLoan(bank: 'New Bank'),
        startedLoan(id: '2', bank: 'Old Bank', place: null),
        application('3', status: 'refused', bank: 'No Bank', reason: 'No'),
      ]),
    );
    expect(find.text('My loan', skipOffstage: false), findsNWidgets(2));
    expect(find.text('Call the bank', skipOffstage: false), findsOneWidget);
    expect(find.textContaining('No Bank', skipOffstage: false), findsNothing);
  });

  testWidgets('everyone else still sees the cars', (tester) async {
    for (final server in [
      // They bought their EV without us.
      EvBackend([]),
      for (final status in ['waiting', 'approved'])
        ApplicationsBackend([application('1', status: status)]),
      for (final status in ['refused', 'cancelled'])
        ApplicationsBackend([application('1', status: status, reason: 'No')]),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await openLoanTab(tester, server);
      expect(find.text('BYD'), findsOneWidget);
      expect(find.text('My loan'), findsNothing);
    }
  });

  testWidgets('it changes when the bank starts the loan', (tester) async {
    final server = ApplicationsBackend([application('1', status: 'approved')]);
    await openLoanTab(tester, server);
    expect(find.text('My loan'), findsNothing);

    server.applications = [startedLoan()];
    await tapOn(tester, find.text('Charging'));
    await tapOn(tester, find.text('Loan'));
    expect(find.text('My loan'), findsOneWidget);
  });

  testWidgets('without internet the loan can be tried again', (tester) async {
    final server = EvBackend([startedLoan()]);
    var listWorks = false;
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) =>
          request.url.path == '/driver/loan-applications' && !listWorks
          ? throw http.ClientException('offline')
          : server.call(request),
    );
    await tapOn(tester, find.text('Loan'));
    expect(find.text(unreachableMessage), findsOneWidget);

    listWorks = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.text('My loan'), findsOneWidget);
  });

  testWidgets('a login that stopped working closes Other EVs', (tester) async {
    final server = EvBackend([startedLoan()])..carsLoggedOut = true;
    await openLoanTab(tester, server);
    await tapOn(tester, find.text('See other EVs'));

    expect(find.text('Other EVs'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });
}
