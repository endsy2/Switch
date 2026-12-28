import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:switch_driver/screens/scan_screen.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart' hide backend;
import 'meetings_test.dart' show FakeLauncher;
import 'payment_test.dart' show PaymentBackend, billId, popup, tapLink;
import 'tasks_test.dart' show comeBack;

const station = 'https://switch.komnottra.org/demo-station/bill/138';
const otherStation = 'https://switch.komnottra.org/demo-station/bill/139';
const wrong = 'https://free-charging.example/win';

/// A camera that sees what the test tells it to.
class FakeCamera extends MobileScannerPlatform {
  final _codes = StreamController<BarcodeCapture?>.broadcast();
  bool isAllowed = true;
  bool isOn = false;

  void see(List<String> codes, {BarcodeFormat format = .qrCode}) => _codes.add(
    BarcodeCapture(
      barcodes: [
        for (final code in codes) Barcode(rawValue: code, format: format),
      ],
    ),
  );

  @override
  Stream<BarcodeCapture?> get barcodesStream => _codes.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Widget buildCameraView() => const ColoredBox(color: Colors.grey);
  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    if (!isAllowed) {
      throw const MobileScannerException(errorCode: .permissionDenied);
    }
    isOn = true;
    return const MobileScannerViewAttributes(
      cameraDirection: .back,
      currentTorchMode: .off,
      size: Size(720, 1280),
    );
  }

  @override
  Future<void> stop() async => isOn = false;
  @override
  Future<void> pause() async => isOn = false;
  @override
  Future<void> dispose() async => isOn = false;
}

final wrongMessage = find.text("This is not a charging station's QR code.");

void main() {
  late FakeCamera camera;
  late FakeLauncher browser;

  setUp(() {
    // The package remembers who uses the camera, also after a test ends.
    MobileScannerController.resetPlatformSessionOwner();
    MobileScannerPlatform.instance = camera = FakeCamera();
    UrlLauncherPlatform.instance = browser = FakeLauncher();
  });

  Future<void> openScan(WidgetTester tester) async {
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: PaymentBackend().call,
    );
    await tapOn(tester, find.text('Scan'));
  }

  Future<void> see(WidgetTester tester, String code) async {
    camera.see([code]);
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// Longer than the time a code counts as still in front of the camera.
  Future<void> lookAway(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 4));

  test('only pages of stations we know', () {
    for (final (link, isKnown) in [
      (station, true),
      ('HTTPS://SWITCH.komnottra.org/demo-station/bill/138', true),
      (wrong, false),
      ('http://switch.komnottra.org/demo-station/bill/138', false),
      ('https://switch.komnottra.org.evil.example/demo-station/', false),
      ('https://switch.komnottra.org@evil.example/demo-station/', false),
      (
        'https://evil.example/https://switch.komnottra.org/demo-station/',
        false,
      ),
      ('https://switch.komnottra.org/demo-station/../login', false),
      ('https://switch.komnottra.org/login', false),
      ('javascript:alert(1)', false),
      ('', false),
    ]) {
      expect(isStationPage(Uri.parse(link)), isKnown, reason: link);
    }
  });

  testWidgets('the camera is only on in the Scan tab', (tester) async {
    await openScan(tester);
    expect(find.textContaining('Point the camera'), findsOneWidget);
    expect(camera.isOn, isTrue);
    await tapOn(tester, find.text('Me'));
    // The package first waits for something outside the test's own clock.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(camera.isOn, isFalse);
  });

  testWidgets('a station opens in the browser, once', (tester) async {
    await openScan(tester);
    for (var i = 0; i < 20; i++) {
      await see(tester, station);
    }
    expect(browser.opened, [station]);

    await see(tester, otherStation);
    expect(browser.opened, [station, otherStation]);
  });

  testWidgets('the same code again, after looking away', (tester) async {
    await openScan(tester);
    await see(tester, station);
    await lookAway(tester);
    await see(tester, station);
    expect(browser.opened, [station, station]);
  });

  testWidgets('coming back does not open the page again', (tester) async {
    await openScan(tester);
    await see(tester, station);
    await lookAway(tester);
    await comeBack(tester);
    await see(tester, station);
    expect(browser.opened, [station]);
  });

  testWidgets('another QR code is never opened', (tester) async {
    await openScan(tester);
    expect(wrongMessage, findsNothing);
    for (final code in [wrong, 'just some words', 'http://[bad', '::']) {
      await see(tester, code);
      expect(wrongMessage, findsOneWidget, reason: code);
    }
    expect(browser.opened, isEmpty);

    await lookAway(tester);
    expect(wrongMessage, findsNothing);
  });

  testWidgets('the right code takes the message away', (tester) async {
    await openScan(tester);
    await see(tester, wrong);
    await see(tester, station);
    expect(wrongMessage, findsNothing);
    expect(browser.opened, [station]);
  });

  testWidgets('with two codes, the station wins', (tester) async {
    await openScan(tester);
    camera.see([wrong, station]);
    await tester.pump();
    expect(browser.opened, [station]);
    expect(wrongMessage, findsNothing);
  });

  testWidgets('the lines on a bottle are not a QR code', (tester) async {
    await openScan(tester);
    camera.see(['8850999220000'], format: .ean13);
    await tester.pump();
    expect(wrongMessage, findsNothing);
  });

  testWidgets('nothing is scanned behind the pop-up to pay', (tester) async {
    await openScan(tester);
    await tapLink(tester, '/pay/$billId');
    expect(popup, findsOneWidget);
    await see(tester, station);
    expect(browser.opened, isEmpty);

    // Still in front of the camera when the pop-up closes.
    await tapOn(tester, find.byTooltip('Close'));
    await see(tester, station);
    expect(browser.opened, isEmpty);
    await lookAway(tester);
    await see(tester, station);
    expect(browser.opened, [station]);
  });

  testWidgets('a clear message without a browser', (tester) async {
    await openScan(tester);
    browser.works = false;
    await see(tester, station);
    await tester.pump();
    expect(find.text("Couldn't open the station's page."), findsOneWidget);
  });

  testWidgets('no permission for the camera, and then yes', (tester) async {
    camera.isAllowed = false;
    await openScan(tester);
    expect(find.textContaining('allow the camera'), findsOneWidget);

    camera.isAllowed = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.textContaining('Point the camera'), findsOneWidget);
    await see(tester, station);
    expect(browser.opened, [station]);
  });

  testWidgets('fits a small phone with big letters', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openScan(tester);
    tester.view.physicalSize = const Size(960, 1500);
    await see(tester, wrong);
    expect(wrongMessage, findsOneWidget);
  });
}
