import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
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
import 'package:switch_driver/features/loan/data/bank.dart';
import 'package:switch_driver/features/loan/data/ev.dart';
import 'package:switch_driver/features/loan/data/loan_application.dart';
import 'package:switch_driver/features/loan/data/paper_picker.dart';
import 'package:switch_driver/features/loan/screens/bank_info_screen.dart';
import 'package:switch_driver/features/loan/screens/loan_estimate_screen.dart';
import 'package:switch_driver/features/loan/screens/loan_papers_screen.dart';
import 'package:switch_driver/features/loan/screens/loan_visit_screen.dart';
import 'package:switch_driver/features/loan/widgets/loan_tracker.dart';
import 'package:switch_driver/features/loan/widgets/loan_widgets.dart';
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

final class FakeFile extends PlatformFile {
  FakeFile(this.name, this.size);
  @override
  final String name;
  final int size;
  @override
  Future<int?> length() async => size;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

LoanApplication application({int incomeCents = 80000}) => LoanApplication(
  ev: sampleEvs[1],
  banks: {sampleBanks.first: (status: LenderStatus.pending, needs: null)},
  papers: const {},
  details: LoanDetails(
    fullName: 'Dara Sok',
    birthDate: DateTime(1990),
    idNumber: '012345678',
    married: false,
    province: 'PP',
    district: 'TK',
    commune: 'BK',
    yearsDriving: 5,
    incomeCents: incomeCents,
    otherLoansCents: 0,
  ),
);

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

  testWidgets('Me switches the app language', (tester) async {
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

  for (final (locale, size, scale) in [
    (const Locale('en'), const Size(390, 844), 1.0),
    (const Locale('km'), const Size(320, 640), 1.5), // small phone, large text: overflow fails
  ]) {
    testWidgets('Loan: EV, bank info, papers, details, estimate, send (${locale.languageCode})', (
      tester,
    ) async {
      addTearDown(() => currentApplication.value = null);
      await open(tester, locale);
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      AppNavigator.goTab(AppTab.loan);
      await tester.pumpAndSettle();
      expect(find.textContaining(r'$'), findsNothing); // no amounts on the start page

      final button = find.descendant(
        of: find.byType(LoanBottomButton),
        matching: find.byType(FilledButton),
      );
      bool buttonOn() => tester.widget<FilledButton>(button).onPressed != null;
      Future<void> tapIn(Finder f) async {
        await tester.scrollUntilVisible(f, 80, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      // Step 1: only the car and its price.
      await tapIn(find.byType(FilledButton));
      expect(find.textContaining(r'$24,900'), findsOneWidget);
      expect(find.textContaining(r'$460.18'), findsNothing);
      expect(buttonOn(), isFalse);
      await tapIn(find.text('Sora e-Sedan'));
      await tester.tap(button);
      await tester.pumpAndSettle();

      // Step 2: a bank is chosen on its own info screen, and can be removed there.
      expect(buttonOn(), isFalse);
      for (final chosen in [true, false, true]) {
        await tapIn(find.text('ACLEDA Bank'));
        expect(find.byType(BankInfoScreen), findsOneWidget);
        expect(find.textContaining(r'$'), findsNothing); // papers only
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(buttonOn(), chosen);
      }
      await tester.tap(button);
      await tester.pumpAndSettle();

      // Step 3: papers are optional; a file that is too big or the wrong type is refused.
      expect(find.byType(LoanPapersScreen), findsOneWidget);
      final realPicker = pickPapers;
      addTearDown(() => pickPapers = realPicker);
      pickPapers = () async => [
        FakeFile('id-front.JPG', 2000),
        FakeFile('huge.pdf', 11 * 1024 * 1024),
        FakeFile('notes.txt', 10),
      ];
      await tapIn(find.byIcon(Icons.add).first);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('id-front.JPG'), findsOneWidget);
      expect(find.text('huge.pdf'), findsNothing);
      expect(find.text('notes.txt'), findsNothing);
      await tapIn(find.byIcon(Icons.close));
      expect(find.text('id-front.JPG'), findsNothing);
      await tapIn(find.byIcon(Icons.add).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      // Step 4: an empty form goes nowhere.
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(currentApplication.value, isNull);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'a'); // one word is not a full name
      await tester.pumpAndSettle();
      expect(tester.state<FormFieldState<String>>(fields.first).hasError, isTrue);
      const values = ['Dara Sok', null, '012345678', 'PP', 'TK', 'BK', '5', '800', '50'];
      for (final (i, v) in values.indexed) {
        await tester.ensureVisible(fields.at(i));
        await tester.pumpAndSettle();
        if (v == null) {
          await tester.tap(fields.at(i));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(TextButton).last); // OK in the date picker
        } else {
          await tester.enterText(fields.at(i), v);
        }
        await tester.pumpAndSettle();
      }
      await tester.tap(button);
      await tester.pumpAndSettle();

      // Step 5: 800 earned - 50 other loans - 460.18 for this one.
      expect(find.byType(LoanEstimateScreen), findsOneWidget);
      expect(currentApplication.value, isNull); // not sent yet
      await tester.scrollUntilVisible(
        find.text(r'$289.82'),
        80,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      final sent = currentApplication.value!;
      expect(sent.details.incomeCents, 80000);
      expect(sent.papers[BankDoc.idCard]!.single.name, 'id-front.JPG');
      expect(sent.banks.keys.map((b) => b.name), ['ACLEDA Bank']);
      expect(sent.banks.values.single.status, LenderStatus.pending);
      expect(sent.sentAt, isNotNull);
      expect(find.byType(LoanTracker), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Loan estimate says when earnings do not cover the loan', (tester) async {
    await open(tester);
    AppNavigator.push(AppRoutes.loanEstimate, args: application(incomeCents: 40000));
    await tester.pumpAndSettle();
    expect(find.text('You are short by'), findsOneWidget);
    expect(find.text(r'$60.18'), findsOneWidget);
    expect(find.textContaining('the bank will decide'), findsOneWidget); // no EV fits $400

    AppNavigator.pop();
    await tester.pumpAndSettle();
    AppNavigator.push(AppRoutes.loanEstimate, args: application(incomeCents: 42000));
    await tester.pumpAndSettle();
    expect(find.textContaining('A cheaper EV'), findsOneWidget); // Volta City 5 fits $420
  });

  for (final (locale, size, scale) in [
    (const Locale('en'), const Size(390, 844), 1.0),
    (const Locale('km'), const Size(320, 640), 1.5), // small phone, large text: overflow fails
  ]) {
    testWidgets('Loan tracker: papers, each answer, visit, apply again (${locale.languageCode})', (
      tester,
    ) async {
      final realPicker = pickPapers;
      addTearDown(() {
        currentApplication.value = null;
        pickPapers = realPicker;
      });
      pickPapers = () async => [FakeFile('paper.pdf', 2000)];
      currentApplication.value = application().copyWith(sentAt: DateTime(2026, 12, 22));
      await open(tester, locale);
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      AppNavigator.goTab(AppTab.loan);
      await tester.pumpAndSettle();
      LoanApplication now() => currentApplication.value!;
      BankAnswer answer() => now().banks.values.single;
      Future<void> tapIn(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      // Waiting: no amounts yet. A missing paper can still be added.
      expect(find.textContaining(r'$'), findsNothing);
      expect(now().papersMissing, 5);
      await tapIn(find.byIcon(Icons.add_circle_outline).first);
      expect(now().papersMissing, 4);

      // The bank asks for a paper: adding it goes back to waiting.
      await tapIn(find.text('docsRequested'));
      await tapIn(find.byIcon(Icons.add));
      expect(answer().status, LenderStatus.pending);
      expect(now().papers[BankDoc.income], hasLength(1));

      // Details open on tap.
      expect(find.text('012345678'), findsNothing);
      await tapIn(find.byType(ExpansionTile));
      expect(find.text('012345678'), findsOneWidget);

      // Declined: apply again goes back to the start page.
      final before = now();
      await tapIn(find.text('declined'));
      await tapIn(find.byType(FilledButton));
      expect(currentApplication.value, isNull);
      expect(find.byType(LoanTracker), findsNothing);

      // Offer: accept, pick a branch, day and time.
      currentApplication.value = before;
      await tester.pumpAndSettle();
      await tapIn(find.text('offered'));
      expect(find.text(r'$460.18'), findsOneWidget);
      await tapIn(find.byType(FilledButton));
      expect(find.byType(LoanVisitScreen), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      await tapIn(find.text('Sen Sok'));
      await tapIn(find.byType(ChoiceChip).at(2)); // first day
      await tapIn(find.byType(ChoiceChip).last); // 15:30
      await tapIn(find.byType(FilledButton));
      final visit = now().visit!;
      expect(visit.branch, 'Sen Sok');
      expect((visit.at.hour, visit.at.minute), (15, 30));
      expect(visit.at.weekday, lessThan(6));
      expect(find.text('ACLEDA Bank · Sen Sok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('every sample bank has a quote for every sample EV', () {
    for (final bank in sampleBanks) {
      expect(bank.quotes.keys, sampleEvs.map((e) => e.name));
    }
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
    expect([5000, 25, 105, 0, 99900, 2490000, 123456789].map(formatCents), [
      r'$50',
      r'$0.25',
      r'$1.05',
      r'$0',
      r'$999',
      r'$24,900',
      r'$1,234,567.89',
    ]);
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
