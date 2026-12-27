import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';

Map<String, Object?> application(
  String id, {
  String status = 'waiting',
  String loan = 'aba-loan-id',
  String bank = 'ABA BANK',
  String? reason,
  String? meetingAt,
  Map<String, Object?>? branch,
  String? decidedAt,
  String? closedAt,
  bool isNew = false,
}) => {
  'id': id,
  'status': status,
  'car': {'brand': 'BYD', 'model': 'Seagull', 'year': 2025},
  'loan_product': {
    'id': loan,
    'name': 'EV Loan',
    'bank': {'name': bank},
  },
  'deposit': '2500.00',
  'loan_amount': '10000.00',
  'interest_rate': '9.50',
  'interest_type': 'declining',
  'months': 48,
  'payment_per_month': '251.23',
  // The 27th at 1:00 in Cambodia.
  'created_at': '2026-12-26T18:00:00Z',
  'decided_at': decidedAt,
  'closed_at': closedAt,
  'refusal_reason': reason,
  'meeting_at': meetingAt,
  'branch': branch,
  'has_new_answer': isNew,
};

/// The normal pretend backend, but this driver has [applications].
class ApplicationsBackend {
  ApplicationsBackend(this.applications);

  List<Map<String, Object?>> applications;
  bool online = true;
  bool loggedIn = true;

  /// The answers the app said the driver saw.
  final seen = <Object?>[];

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    if (request.url.path.startsWith('/driver/loan-applications') && !loggedIn) {
      return http.Response('{}', 401);
    }
    switch (request.url.path) {
      case '/driver/loan-applications' when request.method == 'POST':
        applications = [application('new'), ...applications];
        return http.Response('{}', 201);
      case '/driver/loan-applications':
        return http.Response(jsonEncode(applications), 200);
      case '/driver/loan-applications/seen':
        final ids = jsonDecode(request.body)['application_ids'] as List;
        seen.addAll(ids);
        applications = [
          for (final item in applications)
            ids.contains(item['id'])
                ? {...item, 'has_new_answer': false}
                : item,
        ];
        return http.Response('', 204);
    }
    return backend(request);
  }
}

/// The red numbers on the screen now.
List<String?> redNumbers(WidgetTester tester) => [
  for (final badge in tester.widgetList<Badge>(find.byType(Badge)))
    if (badge.isLabelVisible) (badge.label! as Text).data,
];

Future<void> open(WidgetTester tester, ApplicationsBackend server) =>
    openApp(tester, savedToken: 'good-token', handler: server.call);

Future<void> openList(WidgetTester tester) async {
  await tapOn(tester, find.text('Me'));
  await tapOn(tester, find.text('My applications'));
}

Future<void> openLoans(WidgetTester tester) async {
  await tapOn(tester, find.text('Loan'));
  await tapOn(tester, find.text('BYD'));
  await tapOn(tester, find.text('Seagull 2025'));
}

void main() {
  testWidgets('the driver sees every answer', (tester) async {
    final server = ApplicationsBackend([
      application('1', bank: 'First Bank'),
      application(
        '2',
        bank: 'Second Bank',
        status: 'approved',
        decidedAt: '2026-12-28T02:00:00Z',
      ),
      application(
        '3',
        bank: 'Third Bank',
        status: 'refused',
        reason: 'Too low',
        decidedAt: '2026-12-29T02:00:00Z',
      ),
    ]);
    await open(tester, server);
    // Tall enough for all 3.
    tester.view.physicalSize = const Size(1170, 4500);
    await openList(tester);
    expect(find.text('BYD Seagull 2025'), findsNWidgets(3));
    expect(find.text(r'$251/month for 48 months'), findsNWidgets(3));

    expect(find.text('You applied'), findsNWidgets(3));
    expect(find.text('27 Dec'), findsNWidgets(3));

    for (final text in [
      'First Bank',
      'The bank is looking at it',
      'Second Bank',
      'The bank said yes',
      '28 Dec',
      'The bank will contact you',
      'Third Bank',
      'The bank said no',
      '29 Dec · Reason: Too low',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // The steps that are still to come, except after a no.
    expect(find.text('Meet the bank'), findsNWidgets(2));
    expect(find.text('Your loan starts'), findsNWidgets(2));
    // Nothing was new.
    expect(server.seen, isEmpty);
  });

  testWidgets('what happened after the meeting', (tester) async {
    const branch = {
      'name': 'Olympic',
      'address': 'Street 1',
      'phone': '+85523456789',
      'maps_url': null,
    };
    const meetingAt = '2026-12-28T02:00:00Z';
    await open(
      tester,
      ApplicationsBackend([
        application(
          '1',
          status: 'started',
          meetingAt: meetingAt,
          branch: branch,
          closedAt: '2026-12-28T03:00:00Z',
        ),
        application(
          '2',
          status: 'cancelled',
          reason: 'Never came',
          meetingAt: meetingAt,
          branch: branch,
        ),
      ]),
    );
    await openList(tester);

    expect(find.text('Your loan started'), findsOneWidget);
    expect(find.text('28 Dec · Your Tasks are open now'), findsOneWidget);
    expect(find.text("The loan didn't go ahead"), findsOneWidget);
    // Without the day, like from a backend that doesn't send it.
    expect(find.text('Reason: Never came'), findsOneWidget);
    // The meetings are over.
    expect(find.textContaining('Olympic'), findsNothing);
    expect(find.text('Open in Google Maps'), findsNothing);
  });

  testWidgets('a driver who never applied', (tester) async {
    await open(tester, ApplicationsBackend([]));
    expect(redNumbers(tester), isEmpty);
    await tapOn(tester, find.text('Me'));
    expect(find.text('No applications yet'), findsOneWidget);

    await tapOn(tester, find.text('My applications'));
    expect(find.textContaining('Choose a car in Loan'), findsOneWidget);
  });

  testWidgets('new answers show a red number until the list is opened', (
    tester,
  ) async {
    final server = ApplicationsBackend([
      application('1'),
      application('2', status: 'approved', isNew: true),
      application('3', status: 'refused', reason: 'Too low', isNew: true),
      application('4', status: 'refused', reason: 'Too low'),
    ]);
    await open(tester, server);
    expect(redNumbers(tester), ['2']);

    await tapOn(tester, find.text('Me'));
    expect(find.text('2 new answers'), findsOneWidget);
    expect(redNumbers(tester), ['2', '2']);
    expect(server.seen, isEmpty);

    await tapOn(tester, find.text('My applications'));
    expect(server.seen, ['2', '3']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(redNumbers(tester), isEmpty);
    expect(find.text('1 waiting'), findsOneWidget);
  });

  testWidgets('an answer shows up when the driver comes back to the app', (
    tester,
  ) async {
    final server = ApplicationsBackend([application('1')]);
    await open(tester, server);
    expect(redNumbers(tester), isEmpty);

    server.applications = [application('1', status: 'approved', isNew: true)];
    for (final AppLifecycleState state in [
      .inactive,
      .hidden,
      .paused,
      .hidden,
      .inactive,
      .resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(redNumbers(tester), ['1']);
  });

  testWidgets('without internet the red number stays', (tester) async {
    final server = ApplicationsBackend([
      application('1', status: 'approved', isNew: true),
    ]);
    await open(tester, server);
    server.online = false;
    await openList(tester);
    expect(find.text(unreachableMessage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(redNumbers(tester), ['1', '1']);

    server.online = true;
    await tapOn(tester, find.text('My applications'));
    expect(find.text('The bank said yes'), findsOneWidget);
    expect(server.seen, ['1']);
  });

  testWidgets('a login that stopped working shows the login screen', (
    tester,
  ) async {
    final server = ApplicationsBackend([application('1')]);
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    server.loggedIn = false;
    await tapOn(tester, find.text('My applications'));

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('the next driver on this phone does not see them', (
    tester,
  ) async {
    final server = ApplicationsBackend([
      application('1', status: 'approved', isNew: true),
    ]);
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('Log out'));

    server.applications = [];
    await tester.enterText(find.byType(TextField).first, '012 345 678');
    await tester.enterText(find.byType(TextField).last, 'right');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
    expect(find.text('Tasks'), findsWidgets);
    expect(redNumbers(tester), isEmpty);
  });

  for (final (status, reason, text, canApply) in [
    ('waiting', null, 'Waiting for the bank', false),
    ('approved', null, 'Approved', false),
    ('refused', 'Too low', 'Apply', true),
    ('started', null, 'Loan started', false),
    ('cancelled', 'Never came', 'Apply', true),
  ]) {
    testWidgets('the loan button when the application is $status', (
      tester,
    ) async {
      final server = ApplicationsBackend([
        application('1', status: status, reason: reason),
      ]);
      await open(tester, server);
      if (status == 'started') {
        // The Loan tab shows their own loan now, so the cars are one tap away.
        await tapOn(tester, find.text('Loan'));
        await tapOn(tester, find.text('See other EVs'));
        await tapOn(tester, find.text('BYD'));
        await tapOn(tester, find.text('Seagull 2025'));
      } else {
        await openLoans(tester);
      }

      final buttons = tester.widgetList<FilledButton>(
        find.byType(FilledButton, skipOffstage: false),
      );
      final [aba, other] = [
        for (final button in buttons)
          if ((button.child! as Text).data != 'Show my savings') button,
      ];
      expect((aba.child! as Text).data, text);
      expect(aba.onPressed != null, canApply);
      // The other bank's loan doesn't change.
      expect((other.child! as Text).data, 'Apply');
      expect(other.onPressed, isNotNull);
    });
  }

  testWidgets('the button changes after applying', (tester) async {
    final server = ApplicationsBackend([]);
    await open(tester, server);
    await openLoans(tester);
    await tapOn(tester, find.widgetWithText(FilledButton, 'Apply').first);
    await tester.enterText(find.byType(TextField), '600');
    await tapOn(tester, find.byType(Checkbox));
    await tapOn(tester, find.text('Send application'));
    expect(
      find.text('See the answer in Me, under My applications.'),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Done'));
    expect(find.text('Waiting for the bank'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Apply'), findsOneWidget);
  });
}
