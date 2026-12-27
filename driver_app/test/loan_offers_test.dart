import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/money_bars.dart';

import 'fake_backend.dart';

/// The normal pretend backend, but with savings on every car, and [offers]
/// answering the loan question.
MockClientHandler withOffers(
  FutureOr<http.Response> Function(Map<String, String> choice) offers, {
  int? saved = 183,
}) => (request) async {
  switch (request.url.path) {
    case '/driver/loan-offers':
      return offers(request.url.queryParameters);
    case '/driver/cars':
      return http.Response(
        jsonEncode([
          for (final car in cars)
            {
              ...car,
              if (saved != null)
                'savings': {
                  'fuel_per_month': 312,
                  'charging_per_month': 312 - saved,
                  'saved_per_month': saved,
                },
            },
        ]),
        200,
      );
  }
  return backend(request);
};

http.Response answer(Object body) => http.Response(jsonEncode(body), 200);

Future<void> openSeagull(WidgetTester tester, MockClientHandler handler) async {
  await openApp(tester, savedToken: 'good-token', handler: handler);
  await tester.tap(find.text('Loan'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('BYD'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('BYD'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Seagull 2025'));
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String option) async {
  final chip = find.widgetWithText(ChoiceChip, option);
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the driver compares loans, cheapest first', (tester) async {
    await openSeagull(tester, withOffers((_) => answer(loanOffers)));

    expect(
      find.text(r'You pay $2,500 first. The bank lends you $10,000.'),
      findsOneWidget,
    );
    expect(find.text('9.5% a year on what you still owe'), findsOneWidget);
    expect(find.text('6% a year on the full loan'), findsOneWidget);
    expect(find.text(r'$251/month'), findsOneWidget);
    expect(find.textContaining('· 48 months'), findsNWidgets(2));
    expect(find.text(r'$2,059'), findsOneWidget);
    // In both loans, and in the savings above them.
    expect(find.text('Fuel now'), findsNWidgets(3));
    expect(find.text('With EV'), findsNWidgets(2));
    expect(find.text(r'$380'), findsOneWidget);
    expect(find.text(r'$387'), findsOneWidget);
    expect(find.text(r'Charging $129'), findsNWidgets(2));
    expect(find.text(r'Loan $251'), findsOneWidget);
    expect(find.text(r'Loan $258'), findsOneWidget);

    // Only the first bank is the cheapest.
    expect(find.text('Cheapest'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Cheapest')).dy,
      lessThan(tester.getTopLeft(find.text('Another Bank')).dy),
    );
  });

  testWidgets('it starts at 20% and 48 months, and each tap asks again', (
    tester,
  ) async {
    final asked = <Map<String, String>>[];
    await openSeagull(
      tester,
      withOffers((choice) {
        asked.add(choice);
        return answer(loanOffers);
      }),
    );
    await choose(tester, '40%');
    await choose(tester, '60');

    Map<String, String> question(String deposit, String months) => {
      'car_id': 'seagull-id',
      'deposit_percent': deposit,
      'months': months,
    };
    expect(asked, [
      question('20', '48'),
      question('40', '48'),
      question('40', '60'),
    ]);
  });

  testWidgets('a slow old answer never replaces a newer one', (tester) async {
    final slow = Completer<http.Response>();
    await openSeagull(
      tester,
      withOffers(
        (choice) => switch (choice['deposit_percent']) {
          '30' => slow.future,
          '50' => answer({...loanOffers, 'deposit': '6250.00'}),
          _ => answer(loanOffers),
        },
      ),
    );
    await choose(tester, '30%');
    await choose(tester, '50%');
    slow.complete(answer({...loanOffers, 'deposit': '3750.00'}));
    await tester.pumpAndSettle();

    expect(find.textContaining(r'You pay $6,250 first'), findsOneWidget);
  });

  testWidgets('a message is shown when no loan fits', (tester) async {
    await openSeagull(
      tester,
      withOffers((_) => answer({...loanOffers, 'offers': <Object>[]})),
    );

    expect(
      find.text(
        'No loans for this choice. Try a bigger deposit or different months.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('without answers, only the loan is shown', (tester) async {
    await openSeagull(
      tester,
      withOffers((_) => answer(loanOffers), saved: null),
    );

    expect(find.text(r'$251/month'), findsOneWidget);
    expect(find.text('With EV'), findsNothing);
    expect(find.byType(MoneyBars), findsNothing);
  });

  for (final (saved, charging, total, fuelBar, evBar) in [
    // Costs more than fuel does now.
    (183, 129, 380, 312 / 380, 1),
    // Costs less.
    (300, 12, 263, 1, 263 / 312),
    // Costs the same.
    (251, 61, 312, 1, 1),
    // Even the charging costs more than fuel.
    (-25, 337, 588, 312 / 588, 1),
    // Free charging still works.
    (312, 0, 251, 1, 251 / 312),
  ]) {
    testWidgets('the bars compare \$312 of fuel with \$$total', (tester) async {
      await openSeagull(
        tester,
        withOffers((_) => answer(loanOffers), saved: saved),
      );
      // The first one is above the loans.
      final bars = find.byType(MoneyBars).at(1);
      Iterable<T> inside<T extends Widget>() => tester.widgetList<T>(
        find.descendant(of: bars, matching: find.byType(T)),
      );

      expect(
        [for (final bar in inside<FractionallySizedBox>()) bar.widthFactor],
        [fuelBar, evBar],
      );
      // Fuel, then charging and the loan joined together.
      expect(
        [for (final part in inside<Expanded>()) part.flex],
        [312, if (charging > 0) charging, 251],
      );
      expect(
        find.descendant(of: bars, matching: find.text('\$$total')),
        findsAtLeast(1),
      );
      expect(find.text('Charging \$$charging'), findsNWidgets(2));
    });
  }

  testWidgets('without internet the driver can try again', (tester) async {
    var online = false;
    await openSeagull(
      tester,
      withOffers(
        (_) =>
            online ? answer(loanOffers) : throw http.ClientException('offline'),
      ),
    );
    expect(find.text(unreachableMessage), findsOneWidget);

    online = true;
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('ABA BANK'), findsOneWidget);
  });

  testWidgets('a login that stopped working shows the login screen', (
    tester,
  ) async {
    await openSeagull(tester, withOffers((_) => http.Response('{}', 401)));

    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(find.text('BYD Seagull'), findsNothing);
  });
}
