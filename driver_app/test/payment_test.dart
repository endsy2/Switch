import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/dates.dart';
import 'package:switch_driver/main.dart';
import 'package:switch_driver/money.dart';
import 'package:switch_driver/session.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart' hide backend;
import 'fake_backend.dart' as fake show backend;

const billId = '3f0c1d52-7a3b-4f0e-9c55-0a1b2c3d4e5f';
const otherBillId = '9e8d7c6b-1a2b-4c3d-8e4f-5a6b7c8d9e0f';

Map<String, Object?> reward(
  String id,
  String discount, {
  String type = 'percent',
  String amount = '20.00',
  String? max = '2.00',
}) => {
  'id': id,
  'task_type': 'trips',
  'goal': 100,
  'reward_type': type,
  'reward_amount': amount,
  'reward_max': max,
  'use_by': '2027-01-27',
  'has_expired': false,
  'used_on': null,
  'discount': discount,
};

final twentyPercent = reward('percent-id', '1.60');
final oneDollar = reward(
  'dollar-id',
  '1.00',
  type: 'dollars',
  amount: '1.00',
  max: null,
);

/// A backend with one $8.00 bill, that really takes the money when it is paid.
class PaymentBackend {
  PaymentBackend({this.balance = 3500, List<Map<String, Object?>>? rewards})
    : rewards = rewards ?? [twentyPercent, oneDollar];

  int balance;
  List<Map<String, Object?>> rewards;
  Map<String, Object?>? receipt;
  bool paidBySomeoneElse = false;

  /// What each tap on Pay sent.
  final pays = <Object?>[];

  /// What happens to the next Pay instead of the normal answer.
  Future<http.Response> Function()? onPay;
  bool online = true;
  bool loginWorks = true;

  void takeMoney(String? rewardId) {
    final used = rewards.where((reward) => reward['id'] == rewardId);
    final off = used.isEmpty ? 0 : toCents(used.first['discount']! as String);
    balance -= 800 - off;
    receipt = {
      'discount': _dollars(off),
      'paid': _dollars(800 - off),
      'paid_at': DateTime.now().toUtc().toIso8601String(),
      'balance': _dollars(balance),
    };
  }

  static String _dollars(int cents) => (cents / 100).toStringAsFixed(2);

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    if (!request.url.path.startsWith('/driver/payments/')) {
      return fake.backend(request);
    }
    if (!loginWorks) return http.Response('{}', 401);
    switch (request.url.path) {
      case '/driver/payments/$billId/pay' when request.method == 'POST':
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        pays.add(body);
        final special = onPay;
        onPay = null;
        if (special != null) return special();
        takeMoney(body['reward_id'] as String?);
        return http.Response(jsonEncode(receipt), 200);
      case '/driver/payments/$billId' || '/driver/payments/$otherBillId':
        final isPaid = receipt != null || paidBySomeoneElse;
        final bill = {
          'id': billId,
          'station_name': request.url.path.endsWith(billId)
              ? 'Test Station 1'
              : 'Test Station 2',
          'kwh': '24.00',
          'total': '8.00',
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'is_paid': isPaid,
          'receipt': receipt,
          'balance': _dollars(balance),
          'rewards': isPaid ? const <Object>[] : rewards,
        };
        return http.Response(jsonEncode(bill), 200);
    }
    return http.Response('{}', 404);
  }
}

/// Opens the closed app with a link, like the phone does.
Future<void> openLink(
  WidgetTester tester,
  PaymentBackend server, {
  String link = 'https://switch.komnottra.org/pay/$billId',
  String? savedToken = 'good-token',
}) {
  tester.platformDispatcher.defaultRouteNameTestValue = link;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  return openApp(tester, savedToken: savedToken, handler: server.call);
}

/// Taps a link while the app is already open.
Future<void> tapLink(WidgetTester tester, String link) async {
  final message = const JSONMethodCodec().encodeMethodCall(
    MethodCall('pushRouteInformation', {'location': link, 'state': null}),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    message,
    (_) {},
  );
  await tester.pumpAndSettle();
}

final popup = find.text('Pay for charging');
Finder payButton(String amount) =>
    find.widgetWithText(FilledButton, 'Pay $amount');

void main() {
  test('only a real bill link opens the pop-up', () {
    for (final (link, bill) in [
      ('https://switch.komnottra.org/pay/$billId', billId),
      ('/pay/$billId', billId),
      ('/', null),
      ('/pay', null),
      ('/pay/123', null),
      ('/pay/$billId/more', null),
      ('/loan/$billId', null),
      ('/pay/..%2Floan-applications', null),
      ('/pay/$billId%0A', null),
    ]) {
      expect(billInLink(Uri.parse(link)), bill, reason: link);
    }
  });

  test('money always shows its cents', () {
    expect(toCents('6.40'), 640);
    expect(toCents('1234.56'), 123456);
    expect(formatCents(640), r'$6.40');
    expect(formatCents(800), r'$8.00');
    expect(formatCents(5), r'$0.05');
    expect(formatCents(123456), r'$1,234.56');
  });

  test('today, or the day', () {
    final at = DateTime.utc(2026, 12, 28, 14, 5);
    expect(dayAndTime(at, now: DateTime.utc(2026, 12, 28, 23)), 'today 14:05');
    expect(dayAndTime(at, now: DateTime.utc(2026, 12, 29)), '28 Dec 14:05');
  });

  testWidgets('without a link there is no pop-up', (tester) async {
    await openLink(tester, PaymentBackend(), link: '/');
    expect(popup, findsNothing);
  });

  testWidgets('a link opens the bill, and no reward is chosen', (tester) async {
    await openLink(tester, PaymentBackend());
    for (final text in [
      'Pay for charging',
      'Use a reward',
      'You have 2',
      'You pay',
      'Grab wallet',
      'Demo',
      r'$35.00',
      r'Pay $8.00',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      find.textContaining('Test Station 1 · 24 kWh · today'),
      findsOneWidget,
    );
    expect(find.text('Reward'), findsNothing);
  });

  testWidgets('paying with a reward', (tester) async {
    final server = PaymentBackend();
    await openLink(tester, server);

    await tapOn(tester, find.text('Use a reward'));
    expect(find.text('Use by 27 Jan'), findsNWidgets(2));
    expect(find.text('No reward'), findsOneWidget);
    await tapOn(tester, find.text(r'20% off, up to $2'));
    await tapOn(tester, find.text('Use this reward'));
    expect(find.text('Finish 100 trips'), findsOneWidget);
    expect(find.text(r'−$1.60'), findsOneWidget);
    expect(server.pays, isEmpty);

    await tapOn(tester, payButton(r'$6.40'));
    // The reward, and never a price.
    expect(server.pays, [
      {'reward_id': 'percent-id'},
    ]);
    for (final text in ['Paid', 'You paid', r'$8.00', r'−$1.60', r'$28.60']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tapOn(tester, find.text('Done'));
    expect(find.text('Paid'), findsNothing);
    expect(popup, findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('paying without a reward', (tester) async {
    final server = PaymentBackend(rewards: []);
    await openLink(tester, server);
    expect(find.text('Use a reward'), findsNothing);

    await tapOn(tester, payButton(r'$8.00'));
    expect(server.pays, [
      {'reward_id': null},
    ]);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Reward'), findsNothing);
  });

  testWidgets('a reward can be taken off again', (tester) async {
    final server = PaymentBackend();
    await openLink(tester, server);
    await tapOn(tester, find.text('Use a reward'));
    await tapOn(tester, find.text(r'$1 off'));
    await tapOn(tester, find.text('Use this reward'));
    expect(payButton(r'$7.00'), findsOneWidget);

    await tapOn(tester, find.text(r'$1 off'));
    await tapOn(tester, find.text('No reward'));
    await tapOn(tester, find.text('Use no reward'));
    expect(payButton(r'$8.00'), findsOneWidget);
  });

  testWidgets('closing the rewards goes back to the bill', (tester) async {
    await openLink(tester, PaymentBackend());
    await tapOn(tester, find.text('Use a reward'));
    await tapOn(tester, find.text(r'$1 off'));
    await tapOn(tester, find.byTooltip('Close'));
    // Not chosen without the button.
    expect(payButton(r'$8.00'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Close'));
    expect(popup, findsNothing);
  });

  testWidgets('"Back to the station" leaves the app', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await openLink(tester, PaymentBackend());
    await tapOn(tester, payButton(r'$8.00'));
    await tapOn(tester, find.text('Back to the station'));
    expect(calls, contains('SystemNavigator.pop'));
    expect(find.text('Paid'), findsNothing);
  });

  group('not enough money', () {
    for (final (balance, rewards, words) in [
      // $6.90 is enough with the 20% reward.
      (690, [twentyPercent], ', or use a reward.'),
      // $5.20 isn't enough with any reward.
      (520, [twentyPercent], 'Top up in the Grab app.'),
      (690, <Map<String, Object?>>[], 'Top up in the Grab app.'),
    ]) {
      testWidgets('$balance cents, ${rewards.length} rewards', (tester) async {
        final server = PaymentBackend(balance: balance, rewards: rewards);
        await openLink(tester, server);
        expect(
          find.textContaining('You need ${formatCents(800 - balance)} more.'),
          findsOneWidget,
        );
        expect(find.textContaining(words), findsOneWidget);
        expect(
          tester.widget<FilledButton>(payButton(r'$8.00')).onPressed,
          isNull,
        );
      });
    }

    testWidgets('a reward that helps opens the button', (tester) async {
      final server = PaymentBackend(balance: 690);
      await openLink(tester, server);
      await tapOn(tester, find.text('Use a reward'));
      await tapOn(tester, find.text(r'$1 off'));
      await tapOn(tester, find.text('Use this reward'));
      expect(find.textContaining('or use another reward.'), findsOneWidget);

      await tapOn(tester, find.text(r'$1 off'));
      await tapOn(tester, find.text(r'20% off, up to $2'));
      await tapOn(tester, find.text('Use this reward'));
      await tapOn(tester, payButton(r'$6.40'));
      expect(find.text('Paid'), findsOneWidget);
      expect(server.balance, 50);
    });
  });

  testWidgets('someone else paid it already', (tester) async {
    await openLink(tester, PaymentBackend()..paidBySomeoneElse = true);
    expect(find.text('This bill is already paid'), findsOneWidget);
    expect(find.textContaining('Nothing was taken'), findsOneWidget);
    await tapOn(tester, find.text('OK'));
    expect(find.text('This bill is already paid'), findsNothing);
  });

  testWidgets('someone else pays it while the pop-up is open', (tester) async {
    final server = PaymentBackend();
    await openLink(tester, server);
    server.onPay = () async {
      server.paidBySomeoneElse = true;
      return http.Response('{}', 409);
    };
    await tapOn(tester, payButton(r'$8.00'));
    expect(find.text('This bill is already paid'), findsOneWidget);
  });

  testWidgets('a bill this driver paid shows the Paid page again', (
    tester,
  ) async {
    await openLink(tester, PaymentBackend()..takeMoney(null));
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('This bill is already paid'), findsNothing);
  });

  testWidgets('the reward was used on another phone', (tester) async {
    final server = PaymentBackend();
    await openLink(tester, server);
    await tapOn(tester, find.text('Use a reward'));
    await tapOn(tester, find.text(r'20% off, up to $2'));
    await tapOn(tester, find.text('Use this reward'));
    server.onPay = () async {
      server.rewards = [oneDollar];
      return http.Response('{}', 409);
    };
    await tapOn(tester, payButton(r'$6.40'));
    expect(
      find.textContaining("You can't use this reward anymore"),
      findsOneWidget,
    );
    expect(payButton(r'$8.00'), findsOneWidget);
  });

  group('the internet stops while paying', () {
    for (final wasPaid in [true, false]) {
      testWidgets(wasPaid ? 'after it was paid' : 'before it was paid', (
        tester,
      ) async {
        final server = PaymentBackend();
        await openLink(tester, server);
        server.onPay = () async {
          if (wasPaid) server.takeMoney(null);
          server.online = false;
          throw http.ClientException('offline');
        };
        await tapOn(tester, payButton(r'$8.00'));
        expect(find.text("We don't know yet if you paid"), findsOneWidget);

        // Still no internet: it doesn't pretend to know.
        await tapOn(tester, find.text('Check again'));
        expect(find.text("We don't know yet if you paid"), findsOneWidget);

        server.online = true;
        await tapOn(tester, find.text('Check again'));
        if (wasPaid) {
          expect(find.text('Paid'), findsOneWidget);
        } else {
          expect(find.text("You haven't paid yet. Try again."), findsOneWidget);
          await tapOn(tester, payButton(r'$8.00'));
          expect(find.text('Paid'), findsOneWidget);
        }
        // Taken once.
        expect(server.balance, 2700);
      });
    }
  });

  testWidgets('while paying, the pop-up stays and the button pays once', (
    tester,
  ) async {
    final server = PaymentBackend();
    await openLink(tester, server);
    final answer = Completer<http.Response>();
    server.onPay = () => answer.future;
    await tester.tap(payButton(r'$8.00'));
    await tester.pump();
    expect(find.text('Paying...'), findsOneWidget);

    await tester.tap(find.text('Paying...'), warnIfMissed: false);
    // Above the pop-up.
    await tester.tapAt(const Offset(200, 40));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Paying...'), findsOneWidget);

    server.takeMoney(null);
    answer.complete(http.Response(jsonEncode(server.receipt), 200));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);
    expect(server.pays, hasLength(1));
  });

  testWidgets('a link to a bill that does not exist', (tester) async {
    await openLink(
      tester,
      PaymentBackend(),
      link: '/pay/00000000-0000-4000-8000-000000000000',
    );
    expect(find.text("We can't find this bill"), findsOneWidget);
    await tapOn(tester, find.text('OK'));
    expect(find.text("We can't find this bill"), findsNothing);
  });

  testWidgets('logged out: first the login, then the bill', (tester) async {
    await openLink(tester, PaymentBackend(), savedToken: null);
    expect(popup, findsNothing);
    await tester.enterText(find.byType(TextField).first, '012345678');
    await tester.enterText(find.byType(TextField).last, 'right');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
    expect(popup, findsOneWidget);
  });

  testWidgets('a login that stopped working closes the pop-up', (tester) async {
    await openLink(tester, PaymentBackend()..loginWorks = false);
    expect(popup, findsNothing);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('no internet when the bill opens', (tester) async {
    final server = PaymentBackend();
    await openLink(tester, server, link: '/');
    server.online = false;
    await tapLink(tester, '/pay/$billId');
    expect(find.text(unreachableMessage), findsOneWidget);
    server.online = true;
    await tapOn(tester, find.text('Try again'));
    expect(payButton(r'$8.00'), findsOneWidget);
  });

  testWidgets('a link while the app is open, also on another page', (
    tester,
  ) async {
    await openLink(tester, PaymentBackend(), link: '/');
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My applications'));
    await tapLink(tester, 'https://switch.komnottra.org/pay/$billId');
    expect(popup, findsOneWidget);

    // Closing it goes back to where they were.
    await tapOn(tester, find.byTooltip('Close'));
    expect(find.widgetWithText(AppBar, 'My applications'), findsOneWidget);
  });

  testWidgets('a second link takes the place of the first', (tester) async {
    await openLink(tester, PaymentBackend());
    await tapLink(tester, '/pay/$billId');
    expect(popup, findsOneWidget);
    await tapLink(tester, '/pay/$otherBillId');
    expect(find.textContaining('Test Station 2'), findsOneWidget);
    expect(find.textContaining('Test Station 1'), findsNothing);
  });

  testWidgets('other links do nothing', (tester) async {
    await openLink(tester, PaymentBackend(), link: '/');
    await tapLink(tester, 'https://switch.komnottra.org/login');
    expect(popup, findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('fits a small phone with big letters', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openLink(tester, PaymentBackend(balance: 690));
    tester.view.physicalSize = const Size(960, 1700);
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Use a reward'));
    await tapOn(tester, find.text(r'20% off, up to $2'));
    await tapOn(tester, find.text('Use this reward'));
    await tapOn(tester, payButton(r'$6.40'));
    expect(find.text('Paid'), findsOneWidget);
  });
}
