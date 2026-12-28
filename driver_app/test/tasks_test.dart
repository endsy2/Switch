import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';

Map<String, Object?> task({
  String type = 'distance',
  int goal = 500,
  int progress = 320,
  String rewardType = 'percent',
  String amount = '20.00',
  String? max = '2.00',
  bool hasEnded = false,
  bool isClaimed = false,
}) => {
  'id': 'task-id',
  'type': type,
  'goal': goal,
  'progress': progress,
  'reward_type': rewardType,
  'reward_amount': amount,
  'reward_max': max,
  'ends_on': '2027-01-31',
  'has_ended': hasEnded,
  'is_claimed': isClaimed,
};

Map<String, Object?> reward({bool hasExpired = false, String? usedOn}) => {
  'id': 'reward-id',
  'task_type': 'distance',
  'goal': 500,
  'reward_type': 'percent',
  'reward_amount': '20.00',
  'reward_max': '2.00',
  'use_by': '2027-02-28',
  'has_expired': hasExpired,
  'used_on': usedOn,
};

/// The normal pretend backend, but a bank can start this driver's loan.
class TasksBackend {
  TasksBackend({this.hasEv = false, this.tasks = const []});

  bool hasEv;
  List<Map<String, Object?>> tasks;
  List<Map<String, Object?>> rewards = [];
  bool online = true;

  /// What the backend answers when the driver taps Claim.
  int claimStatus = 200;
  int claims = 0;

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    switch (request.url.path) {
      case '/driver/tasks/task-id/claim' when request.method == 'POST':
        claims++;
        if (claimStatus != 200) return http.Response('{}', claimStatus);
        tasks = [task(progress: 500, isClaimed: true)];
        rewards = [reward()];
        return http.Response(jsonEncode(reward()), 200);
      case '/driver/rewards':
        return http.Response(
          jsonEncode(rewards),
          claimStatus == 401 ? 401 : 200,
        );
      case '/driver/me':
        final driver = {
          'full_name': 'Dara',
          'phone': '+85512345678',
          'has_ev': hasEv,
          'fuel_per_day': '12.00',
          'km_per_day': 120,
        };
        return http.Response(jsonEncode(driver), 200);
      case '/driver/tasks':
        return http.Response(jsonEncode(tasks), hasEv ? 200 : 403);
    }
    return backend(request);
  }
}

final locked = find.text('Tasks are for EV drivers');
final unlocked = find.textContaining('No tasks yet');

/// How full each bar is, from 0 to 1.
List<double?> bars(WidgetTester tester) => [
  for (final bar in tester.widgetList<LinearProgressIndicator>(
    find.byType(LinearProgressIndicator),
  ))
    bar.value,
];

Future<void> comeBack(WidgetTester tester) async {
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
}

Future<void> open(WidgetTester tester, TasksBackend server) =>
    openApp(tester, savedToken: 'good-token', handler: server.call);

void main() {
  testWidgets('without an EV, Tasks are locked and lead to the loans', (
    tester,
  ) async {
    await open(tester, TasksBackend());
    expect(locked, findsOneWidget);
    expect(unlocked, findsNothing);

    await tapOn(tester, find.text('Apply for an EV loan'));
    expect(find.text('BYD'), findsOneWidget);
    expect(locked, findsNothing);
  });

  testWidgets('with an EV, Tasks are open', (tester) async {
    await open(tester, TasksBackend(hasEv: true));
    expect(unlocked, findsOneWidget);
    expect(locked, findsNothing);
  });

  testWidgets('Tasks open when the bank starts the loan', (tester) async {
    final server = TasksBackend();
    await open(tester, server);
    server.hasEv = true;

    await tapOn(tester, find.byIcon(Icons.checklist));
    expect(unlocked, findsOneWidget);
  });

  testWidgets('Tasks open when the driver comes back to the app', (
    tester,
  ) async {
    final server = TasksBackend();
    await open(tester, server);
    server.hasEv = true;

    await comeBack(tester);
    expect(unlocked, findsOneWidget);
  });

  testWidgets('each task shows the goal, progress and reward', (tester) async {
    await open(
      tester,
      TasksBackend(
        hasEv: true,
        tasks: [
          task(),
          task(
            type: 'trips',
            goal: 100,
            progress: 120,
            rewardType: 'dollars',
            amount: '1.50',
            max: null,
            hasEnded: true,
          ),
        ],
      ),
    );

    for (final text in [
      'Drive 500 km',
      '320 of 500 km',
      '20%',
      r'off one charge, up to $2',
      'Ends 31 Jan',
      'Finish 100 trips',
      '120 of 100 trips',
      r'$1.50',
      'off one charge',
      'Ended 31 Jan',
      // Only the second one is finished.
      'Claim',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // Never more than full.
    expect(bars(tester), [0.64, 1]);
  });

  testWidgets('the bar moves when the driver comes back to the app', (
    tester,
  ) async {
    final server = TasksBackend(hasEv: true, tasks: [task(progress: 100)]);
    await open(tester, server);
    expect(bars(tester), [0.2]);

    server.tasks = [task(progress: 500)];
    await comeBack(tester);
    expect(bars(tester), [1]);
    expect(find.text('Claim'), findsOneWidget);
  });

  testWidgets('claiming puts the reward in My rewards', (tester) async {
    final server = TasksBackend(hasEv: true, tasks: [task(progress: 500)]);
    await open(tester, server);

    await tapOn(tester, find.text('Claim'));
    expect(server.claims, 1);
    expect(find.textContaining('under My rewards'), findsOneWidget);
    expect(find.text('Claimed'), findsOneWidget);
    expect(find.text('Claim'), findsNothing);

    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My rewards'));
    for (final text in [
      '20%',
      r'off one charge, up to $2',
      'Drive 500 km',
      'Use by 28 Feb',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  for (final (status, message) in [
    (404, "This task is over, so it can't be claimed anymore."),
    (409, "This task isn't finished yet."),
    (500, unreachableMessage),
  ]) {
    testWidgets('a clear message when claiming answers $status', (
      tester,
    ) async {
      final server = TasksBackend(hasEv: true, tasks: [task(progress: 500)])
        ..claimStatus = status;
      await open(tester, server);
      await tapOn(tester, find.text('Claim'));
      expect(find.text(message), findsOneWidget);

      // The button works again.
      server.claimStatus = 200;
      await tapOn(tester, find.text('Claim'));
      expect(find.text('Claimed'), findsOneWidget);
    });
  }

  testWidgets('a used reward shows the day, also after it expired', (
    tester,
  ) async {
    final server = TasksBackend(hasEv: true)
      ..rewards = [reward(usedOn: '2026-12-28', hasExpired: true)];
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My rewards'));
    expect(find.text('Used on 28 Dec'), findsOneWidget);
    expect(find.textContaining('28 Feb'), findsNothing);
  });

  testWidgets('no rewards yet, and expired ones', (tester) async {
    final server = TasksBackend(hasEv: true);
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My rewards'));
    expect(find.textContaining('No rewards yet'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    server.rewards = [reward(hasExpired: true)];
    await tapOn(tester, find.text('My rewards'));
    expect(find.text('Expired on 28 Feb'), findsOneWidget);
  });

  testWidgets('My rewards without internet', (tester) async {
    final server = TasksBackend(hasEv: true)..rewards = [reward()];
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    server.online = false;
    await tapOn(tester, find.text('My rewards'));
    expect(find.text(unreachableMessage), findsOneWidget);

    server.online = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.textContaining('Use by 28 Feb'), findsOneWidget);
  });

  testWidgets('a login that stopped working closes My rewards', (tester) async {
    final server = TasksBackend(hasEv: true)..claimStatus = 401;
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My rewards'));
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('without internet, the driver can try again', (tester) async {
    final server = TasksBackend(hasEv: true, tasks: [task()]);
    await open(tester, server);
    await tapOn(tester, find.text('Me'));
    server.online = false;
    await tapOn(tester, find.text('Tasks'));
    expect(find.text(unreachableMessage), findsOneWidget);

    server.online = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.text('320 of 500 km'), findsOneWidget);
  });

  testWidgets('without internet, open Tasks stay open', (tester) async {
    final server = TasksBackend(hasEv: true);
    await open(tester, server);
    server.online = false;

    await tapOn(tester, find.byIcon(Icons.checklist));
    expect(unlocked, findsOneWidget);
  });
}
