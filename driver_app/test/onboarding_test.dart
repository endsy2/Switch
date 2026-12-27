import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/money_row.dart';

import 'fake_backend.dart';
import 'savings_test.dart' show SavingsBackend, answer, savings, typed;

const question = 'Want to switch to an EV?';

Future<void> open(WidgetTester tester, SavingsBackend server) =>
    openApp(tester, savedToken: 'good-token', handler: server.call);

Future<void> seeSavings(WidgetTester tester) =>
    answer(tester, '12', '120', 'See my savings');

String amount(WidgetTester tester, String label) =>
    tester.widget<MoneyRow>(find.widgetWithText(MoneyRow, label)).amount;

void main() {
  testWidgets('a new driver answers, sees the savings and goes to the cars', (
    tester,
  ) async {
    final server = SavingsBackend();
    server.savingsByModel['Dolphin'] = savings(150);
    await open(tester, server);
    expect(find.text(question), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await seeSavings(tester);
    expect(server.saves, [
      {'fuel_per_day': '12', 'km_per_day': 120},
    ]);
    // Saving must not skip this screen.
    expect(find.text(r'$150 to $183 a month'), findsOneWidget);
    expect(amount(tester, 'Fuel now'), r'$312/month');
    expect(amount(tester, 'Charging an EV'), r'$129 to $162/month');

    await tester.tap(find.text('See EV cars'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Find your EV'), findsOneWidget);
    expect(find.text('BYD'), findsOneWidget);
    expect(find.text('How much could you save?'), findsNothing);
  });

  testWidgets('only drivers without an EV and without answers see it', (
    tester,
  ) async {
    for (final (server, seen) in [
      (SavingsBackend(), true),
      (SavingsBackend(hasEv: true), false),
      (SavingsBackend(fuel: '12.00', km: 120), false),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await open(tester, server);
      expect(find.text(question), seen ? findsOneWidget : findsNothing);
      expect(find.byType(NavigationBar), seen ? findsNothing : findsOneWidget);
    }
  });

  testWidgets('closing the app on the savings does not repeat the questions', (
    tester,
  ) async {
    final server = SavingsBackend();
    await open(tester, server);
    await seeSavings(tester);

    await tester.pumpWidget(const SizedBox());
    await open(tester, server);
    expect(find.text(question), findsNothing);
    expect(find.widgetWithText(AppBar, 'Tasks'), findsOneWidget);
  });

  testWidgets('going back keeps the answers, and they can be changed', (
    tester,
  ) async {
    final server = SavingsBackend();
    await open(tester, server);
    await seeSavings(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(question), findsOneWidget);
    expect(typed(tester), ['12', '120']);

    await answer(tester, '15', '150', 'See my savings');
    expect(server.saves.last, {'fuel_per_day': '15', 'km_per_day': 150});
    expect(find.text('See EV cars'), findsOneWidget);
  });

  testWidgets('one amount, "up to" or no savings, depending on the cars', (
    tester,
  ) async {
    for (final (byModel, text) in [
      ({'Seagull': savings(183)}, r'$183 a month'),
      (
        {'Seagull': savings(183), 'Dolphin': savings(-25)},
        r'up to $183 a month',
      ),
      ({'Dolphin': savings(-25)}, 'Here are the EVs you can get'),
      (<String, Map<String, Object>>{}, 'Here are the EVs you can get'),
    ]) {
      final server = SavingsBackend();
      server.savingsByModel
        ..clear()
        ..addAll(byModel);
      await tester.pumpWidget(const SizedBox());
      await open(tester, server);
      await seeSavings(tester);

      expect(find.text(text), findsOneWidget);
      expect(
        find.byType(MoneyRow),
        text.startsWith('Here') ? findsNothing : findsNWidgets(2),
      );
      expect(find.text('See EV cars'), findsOneWidget);
    }
  });

  testWidgets('without internet the driver can try again on both screens', (
    tester,
  ) async {
    final server = SavingsBackend();
    var carsWork = false;
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) => request.url.path == '/driver/cars' && !carsWork
          ? throw http.ClientException('offline')
          : server.call(request),
    );

    server.online = false;
    await seeSavings(tester);
    expect(find.text(unreachableMessage), findsOneWidget);
    expect(typed(tester), ['12', '120']);

    server.online = true;
    await tester.tap(find.text('See my savings'));
    await tester.pumpAndSettle();
    expect(find.text(unreachableMessage), findsOneWidget);

    carsWork = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(r'up to $183 a month'), findsOneWidget);
  });

  testWidgets('logging out works, also when the login stops working', (
    tester,
  ) async {
    await open(tester, SavingsBackend());
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);

    final server = SavingsBackend();
    await tester.pumpWidget(const SizedBox());
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) async => request.url.path == '/driver/cars'
          ? http.Response('{}', 401)
          : await server.call(request),
    );
    await seeSavings(tester);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });
}
