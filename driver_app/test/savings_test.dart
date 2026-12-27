import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/money_bars.dart';

import 'fake_backend.dart';

Map<String, Object> savings(int saved) => {
  'fuel_per_month': 312,
  'charging_per_month': 312 - saved,
  'saved_per_month': saved,
};

/// A pretend backend that remembers the driver's answers.
class SavingsBackend {
  SavingsBackend({this.hasEv = false, this.fuel, this.km});

  /// A driver with an EV and no answers skips the onboarding.
  final bool hasEv;
  String? fuel;
  int? km;
  bool online = true;
  final saves = <Object?>[];

  /// Seagull saves money, Bingo has no battery size, and Dolphin costs more.
  final savingsByModel = {'Seagull': savings(183), 'Dolphin': savings(-25)};

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    switch (request.url.path) {
      case '/driver/me':
        if (request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          saves.add(body);
          fuel = double.parse(body['fuel_per_day'] as String)
              .toStringAsFixed(2);
          km = body['km_per_day'] as int;
        }
        return http.Response(
          jsonEncode({
            'full_name': 'Dara',
            'phone': '+85512345678',
            'has_ev': hasEv,
            'fuel_per_day': fuel,
            'km_per_day': km,
          }),
          200,
        );
      case '/driver/cars':
        return http.Response(
          jsonEncode([
            for (final car in cars)
              {
                ...car,
                'savings': fuel == null ? null : savingsByModel[car['model']],
              },
          ]),
          200,
        );
    }
    return backend(request);
  }
}

Future<void> openTab(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

Future<void> answer(
  WidgetTester tester,
  String fuel,
  String km,
  String button,
) async {
  await tester.enterText(find.byType(TextField).first, fuel);
  await tester.enterText(find.byType(TextField).last, km);
  await tester.tap(find.text(button));
  await tester.pumpAndSettle();
}

/// What is typed in the 2 fields.
List<String> typed(WidgetTester tester) => [
  for (final field in tester.widgetList<TextField>(find.byType(TextField)))
    field.controller!.text,
];

void main() {
  testWidgets('answering on the Loan tab shows the savings everywhere', (
    tester,
  ) async {
    final server = SavingsBackend(hasEv: true);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Loan');

    // They can see the cars without answering.
    expect(find.text('How much could you save?'), findsOneWidget);
    expect(find.text('BYD'), findsOneWidget);
    expect(find.textContaining('Save up to'), findsNothing);

    await answer(tester, '12', '120', 'Show my savings');
    expect(server.saves, [
      {'fuel_per_day': '12', 'km_per_day': 120},
    ]);
    expect(find.text('How much could you save?'), findsNothing);
    // Only BYD: Wuling's car has no battery size.
    expect(find.text(r'Save up to about $183/month'), findsOneWidget);

    await tester.tap(find.text('BYD'));
    await tester.pumpAndSettle();
    // Only Seagull: Dolphin would cost more.
    expect(find.text(r'Save about $183/month'), findsOneWidget);
    expect(find.textContaining('Save about'), findsOneWidget);

    await tester.tap(find.text('Seagull 2025'));
    await tester.pumpAndSettle();
    expect(find.text('You save about'), findsOneWidget);
    expect(find.text(r'$183/month'), findsOneWidget);
    // The first ones are above the loans.
    final bars = find.byType(MoneyBars).first;
    for (final amount in [r'$312', r'$129']) {
      expect(
        find.descendant(of: bars, matching: find.text(amount)),
        findsOneWidget,
        reason: amount,
      );
    }
    // The bars are as long as the amounts.
    expect(
      [
        for (final bar in tester.widgetList<FractionallySizedBox>(
          find.descendant(
            of: bars,
            matching: find.byType(FractionallySizedBox),
          ),
        ))
          bar.widthFactor,
      ],
      [1, 129 / 312],
    );
  });

  testWidgets('a car that costs more says so', (tester) async {
    final server = SavingsBackend(fuel: '12.00', km: 120);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Loan');
    await tester.tap(find.text('BYD'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Dolphin 2026'), 200);
    await tester.tap(find.text('Dolphin 2026'));
    await tester.pumpAndSettle();

    expect(
      find.text(r'This car costs you about $25/month more'),
      findsOneWidget,
    );
    expect(find.text('You save about'), findsNothing);
  });

  testWidgets('a car without a battery size shows no savings', (tester) async {
    final server = SavingsBackend(fuel: '12.00', km: 120);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Loan');
    await tester.scrollUntilVisible(find.text('Wuling'), 200);
    await tester.tap(find.text('Wuling'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bingo 2025'));
    await tester.pumpAndSettle();

    expect(find.text('2025 · up to 333 km on a full battery'), findsOneWidget);
    expect(find.text('You save about'), findsNothing);
    expect(find.text('Fuel now'), findsNothing);
  });

  testWidgets('the answers can be changed in My driving', (tester) async {
    final server = SavingsBackend(fuel: '12.00', km: 120);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Me');
    expect(find.text(r'$12 fuel · 120 km a day'), findsOneWidget);

    await openTab(tester, 'My driving');
    expect(typed(tester), ['12', '120']);

    // Some keyboards only have a comma.
    await answer(tester, '9,50', '80', 'Save');
    expect(find.text('Saved.'), findsOneWidget);
    expect(server.saves, [
      {'fuel_per_day': '9.50', 'km_per_day': 80},
    ]);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(r'$9.50 fuel · 80 km a day'), findsOneWidget);
    await openTab(tester, 'My driving');
    expect(typed(tester), ['9.50', '80']);
  });

  testWidgets('a login that stopped working closes My driving', (tester) async {
    final server = SavingsBackend(fuel: '12.00', km: 120);
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) async => request.method == 'PATCH'
          ? http.Response('{}', 401)
          : await server.call(request),
    );
    await openTab(tester, 'Me');
    await openTab(tester, 'My driving');
    await answer(tester, '15', '100', 'Save');

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('wrong numbers are not sent', (tester) async {
    final server = SavingsBackend(hasEv: true);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Me');
    await openTab(tester, 'My driving');

    for (final fuel in ['', '0', '-5', '200.01', '1.234', 'abc']) {
      await answer(tester, fuel, '120', 'Save');
      expect(
        find.text(r'Enter your fuel per day, from $0.01 to $200.'),
        findsOneWidget,
        reason: 'fuel "$fuel"',
      );
    }
    for (final km in ['', '0', '1001', '10.5']) {
      await answer(tester, '12', km, 'Save');
      expect(
        find.text('Enter your km per day, from 1 to 1000.'),
        findsOneWidget,
        reason: 'km "$km"',
      );
    }
    expect(server.saves, isEmpty);
  });

  testWidgets('without internet the answers stay typed in', (tester) async {
    final server = SavingsBackend(hasEv: true);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await openTab(tester, 'Loan');

    server.online = false;
    await answer(tester, '12', '120', 'Show my savings');
    expect(find.text(unreachableMessage), findsOneWidget);
    expect(typed(tester), ['12', '120']);

    server.online = true;
    await tester.tap(find.text('Show my savings'));
    await tester.pumpAndSettle();
    expect(find.text(r'Save up to about $183/month'), findsOneWidget);
  });
}
