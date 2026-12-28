import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/car_photo.dart';
import 'package:switch_driver/widgets/step_list.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'applications_test.dart' show ApplicationsBackend, application;
import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';
import 'meetings_test.dart' show FakeLauncher, branch;

Map<String, Object?> startedLoan({
  String id = '1',
  String bank = 'ABA BANK',
  Map<String, Object?>? place = branch,
}) => {
  ...application(
    id,
    status: 'started',
    bank: bank,
    meetingAt: place == null ? null : '2026-12-26T02:00:00Z',
    branch: place,
    // Already 27 December in Cambodia.
    closedAt: '2026-12-26T18:00:00Z',
  ),
  'car': {
    'brand': 'BYD',
    'model': 'Seagull',
    'year': 2025,
    'photo': 'seagull.webp',
  },
};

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
    for (final text in [
      'About',
      r'$251',
      'a month, to ABA BANK',
      'BYD Seagull 2025',
      'Started 27 Dec 2026',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      tester.widget<CarPhoto>(find.byType(CarPhoto)).photo,
      'seagull.webp',
    );
    for (final (label, value) in [
      ('Loan', r'$10,000'),
      ('Deposit', r'$2,500'),
      ('Length', '48 months'),
      ('Interest', '9.5% a year on what you still owe'),
    ]) {
      expect(
        find.descendant(
          of: find.widgetWithText(Row, label),
          matching: find.text(value),
        ),
        findsOneWidget,
        reason: label,
      );
    }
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
    expect(find.text('a month, to New Bank'), findsOneWidget);
    expect(find.text('Call the bank'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('a month, to Old Bank'), findsOneWidget);
    // Still only the button of the first loan.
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

  for (final (status, now, done) in [
    ('waiting', 'Answer', ['Applied']),
    ('approved', 'Meeting', ['Applied', 'Answer']),
  ]) {
    testWidgets('the progress above the cars when $status', (tester) async {
      await openLoanTab(
        tester,
        ApplicationsBackend([application('1', status: status)]),
      );
      expect(find.widgetWithText(AppBar, 'Loan'), findsOneWidget);
      for (final text in [
        'My application',
        'BYD Seagull 2025',
        'ABA BANK',
        'Find your EV',
        'BYD',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final steps = tester.widget<StepLine>(find.byType(StepLine)).steps;
      expect(
        [
          for (final step in steps)
            if (step.mark == .now) step.title,
        ],
        [now],
      );
      expect([
        for (final step in steps)
          if (step.mark == .done) step.title,
      ], done);
      expect(steps.last.title, 'Loan starts');
    });
  }

  testWidgets('tapping it opens My applications', (tester) async {
    final server = ApplicationsBackend([
      application('1', status: 'approved', isNew: true),
    ]);
    await openLoanTab(tester, server);
    // Only the list itself has the whole answer.
    expect(server.seen, isEmpty);

    await tapOn(tester, find.text('BYD Seagull 2025'));
    expect(find.widgetWithText(AppBar, 'My applications'), findsOneWidget);
    expect(find.text('The bank said yes'), findsOneWidget);
    expect(server.seen, ['1']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Loan'), findsOneWidget);
  });

  testWidgets('only applications that are not over are shown', (tester) async {
    await openLoanTab(
      tester,
      ApplicationsBackend([
        application('1', status: 'approved', bank: 'Yes Bank'),
        application('2', bank: 'Slow Bank'),
        application('3', status: 'refused', bank: 'No Bank', reason: 'No'),
        application('4', status: 'cancelled', bank: 'Old Bank', reason: 'No'),
      ]),
    );
    expect(find.text('My applications'), findsOneWidget);
    expect(find.text('Yes Bank'), findsOneWidget);
    expect(find.text('Slow Bank'), findsOneWidget);
    expect(find.text('No Bank'), findsNothing);
    expect(find.text('Old Bank'), findsNothing);
  });

  testWidgets('without an application in progress nothing is above the cars', (
    tester,
  ) async {
    for (final applications in [
      <Map<String, Object?>>[],
      [application('1', status: 'refused', reason: 'No')],
    ]) {
      await tester.pumpWidget(const SizedBox());
      await openLoanTab(tester, ApplicationsBackend(applications));
      expect(find.widgetWithText(AppBar, 'Find your EV'), findsOneWidget);
      expect(find.byType(StepLine), findsNothing);
    }
  });

  testWidgets('pulling down also gets the answer', (tester) async {
    final server = ApplicationsBackend([application('1')]);
    await openLoanTab(tester, server);

    server.applications = [application('1', status: 'approved')];
    await tester.fling(find.text('My application'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    final steps = tester.widget<StepLine>(find.byType(StepLine)).steps;
    expect(steps[1].mark, StepMark.done);
    expect(steps[2].mark, StepMark.now);
  });

  testWidgets('the progress fits a small phone with big letters', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openLoanTab(tester, ApplicationsBackend([application('1')]));
    tester.view.physicalSize = const Size(960, 1704);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(StepLine), findsOneWidget);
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
