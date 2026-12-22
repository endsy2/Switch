import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/core/api_client.dart';
import 'package:switch_driver/core/app_locale.dart';
import 'package:switch_driver/core/money.dart';
import 'package:switch_driver/core/navigation/app_navigator.dart';
import 'package:switch_driver/features/charge/data/station.dart';
import 'package:switch_driver/features/charge/data/tile_client.dart';
import 'package:switch_driver/features/charge/widgets/station_widgets.dart';
import 'package:switch_driver/features/tasks/data/driver_task.dart';
import 'package:switch_driver/features/tasks/widgets/task_widgets.dart';
import 'package:switch_driver/main.dart';

Future<void> open(WidgetTester tester, [Locale locale = const Locale('en')]) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  AppNavigator.tab.value = AppTab.tasks;
  await tester.pumpWidget(SwitchApp(locale: locale));
  await tester.pumpAndSettle();
}

void main() {
  // Real font, so layout checks use real text widths.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await (FontLoader(
      'KantumruyPro',
    )..addFont(rootBundle.load('assets/fonts/KantumruyPro-wght.ttf'))).load();
  });

  testWidgets('4 tabs render and switch', (tester) async {
    await open(tester);
    for (final l in ['Tasks', 'Charge', 'Loan', 'Me']) {
      expect(find.text(l), findsWidgets);
    }
    await tester.tap(find.text('Loan').last);
    await tester.pumpAndSettle();
    expect(AppNavigator.tab.value, AppTab.loan);
  });

  testWidgets('Khmer is the default locale', (tester) async {
    await tester.pumpWidget(const SwitchApp());
    await tester.pumpAndSettle();
    expect(find.text('កម្ចី'), findsWidgets);
  });

  testWidgets('Me switches the app language; data sharing starts off', (tester) async {
    addTearDown(() => appLocale.value = null);
    await open(tester, const Locale('km'));
    // Small phone with large text, so an overflow fails the test.
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    AppNavigator.goTab(AppTab.me);
    await tester.pumpAndSettle();

    Future<void> scrollAndTap(Finder f) async {
      await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await scrollAndTap(find.text('English'));
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Loan'), findsWidgets);

    bool sharing() => tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;
    expect(sharing(), isFalse);
    await scrollAndTap(find.byType(SwitchListTile));
    expect(sharing(), isTrue);

    await tester.ensureVisible(find.text('ខ្មែរ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ខ្មែរ'));
    await tester.pumpAndSettle();
    expect(find.text('ភាសា'), findsOneWidget);
  });

  testWidgets('Me shows the driver; rows open the Loan tab or say coming soon', (tester) async {
    await open(tester);
    AppNavigator.goTab(AppTab.me);
    await tester.pumpAndSettle();
    for (final l in ['Dara Sok', 'Car', 'Applied for an EV']) {
      expect(find.text(l), findsOneWidget);
    }
    await tester.tap(find.text('Insurance'));
    await tester.pumpAndSettle();
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.tap(find.text('My loan'));
    await tester.pumpAndSettle();
    expect(AppNavigator.tab.value, AppTab.loan);
  });

  testWidgets('claiming swaps the hero to the next closest reward', (tester) async {
    await open(tester);
    expect(find.text('2 tasks done · 1 to claim'), findsOneWidget);
    await tester.tap(find.text('Claim 20% off'));
    await tester.pumpAndSettle();
    expect(find.text('3 tasks done · 0 to claim'), findsOneWidget);
    expect(tester.widget<RewardHero>(find.byType(RewardHero)).task!.titleEn, 'Complete 20 trips');
  });

  testWidgets('a charging task opens the Charge tab', (tester) async {
    await open(tester);
    await tester.scrollUntilVisible(
      find.text('Find a station').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find a station').first);
    await tester.pumpAndSettle();
    expect(AppNavigator.tab.value, AppTab.charge);
  });

  testWidgets('station swipe, pin tap, search and empty state', (tester) async {
    await open(tester);
    AppNavigator.goTab(AppTab.charge);
    await tester.pumpAndSettle();
    String selected() => tester
        .widgetList<StationCard>(find.byType(StationCard))
        .singleWhere((c) => c.selected)
        .station
        .name;
    expect(selected(), 'Toul Kork Charge Hub');
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(selected(), 'BKK1 Green Point');

    await tester.tap(find.byTooltip('My location'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is StationPin && w.station.name == 'Riverside EV Stop'),
    );
    await tester.pumpAndSettle();
    expect(selected(), 'Riverside EV Stop');

    await tester.enterText(find.byType(TextField), 'bkk1');
    await tester.pumpAndSettle();
    expect(selected(), 'BKK1 Green Point');
    await tester.tap(find.text('Free now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show all stations'));
    await tester.pumpAndSettle();
    expect(selected(), 'Toul Kork Charge Hub');
  });

  testWidgets('large text on a small phone does not overflow', (tester) async {
    await open(tester, const Locale('km'));
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    AppNavigator.goTab(AppTab.charge);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('stations sort nearest first; prices and cells are exact', () {
    final all = findStations(sampleStations, driverPoint);
    expect(all.first.name, 'Toul Kork Charge Hub');
    expect(all.first.kmFrom(driverPoint), closeTo(1.2, 0.1));
    expect(all.first.driverPriceCents, 20);
    expect(sampleTasks.take(3).map((x) => (x.cellsOn, x.cells)), [(10, 10), (14, 20), (2, 3)]);
  });

  test('a stalled map tile fails instead of hanging', () async {
    final hung = MockClient((_) => Completer<http.Response>().future);
    final client = TileClient(inner: hung, stall: const Duration(milliseconds: 20));
    await expectLater(client.get(Uri.parse('https://t/1.png')), throwsA(isA<TimeoutException>()));
    final ok = TileClient(inner: MockClient((_) async => http.Response('tile', 200)));
    expect((await ok.get(Uri.parse('https://t/1.png'))).body, 'tile');
  });

  test('cents format without floats', () {
    expect([5000, 25, 105, 0].map(formatCents), [r'$50', r'$0.25', r'$1.05', r'$0']);
  });

  test('ApiClient sends the token only to our API and maps errors', () async {
    final seen = <String?>[];
    final dio = Dio();
    final client = ApiClient(dio: dio, readToken: () async => 'jwt');
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          seen.add(o.headers['Authorization'] as String?);
          final res = Response(requestOptions: o, statusCode: 401, data: <String, dynamic>{});
          o.path == '/fail'
              ? h.reject(
                  DioException.badResponse(statusCode: 401, requestOptions: o, response: res),
                )
              : h.resolve(
                  Response(requestOptions: o, statusCode: 200, data: <String, dynamic>{'ok': true}),
                );
        },
      ),
    );
    expect(await client.get('/health'), {'ok': true});
    await client.get('https://example.com/x');
    expect(seen, ['Bearer jwt', null]);
    await expectLater(
      client.get('/fail'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
    );
  });
}
