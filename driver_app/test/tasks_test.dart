import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';

/// The normal pretend backend, but a bank can start this driver's loan.
class TasksBackend {
  TasksBackend({this.hasEv = false});

  bool hasEv;
  bool online = true;

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    if (request.url.path != '/driver/me') return backend(request);
    final driver = {
      'full_name': 'Dara',
      'phone': '+85512345678',
      'has_ev': hasEv,
    };
    return http.Response(jsonEncode(driver), 200);
  }
}

final locked = find.text('Tasks are for EV drivers');
final unlocked = find.text('No tasks yet');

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
    expect(unlocked, findsOneWidget);
  });

  testWidgets('without internet, open Tasks stay open', (tester) async {
    final server = TasksBackend(hasEv: true);
    await open(tester, server);
    server.online = false;

    await tapOn(tester, find.byIcon(Icons.checklist));
    expect(unlocked, findsOneWidget);
  });
}
