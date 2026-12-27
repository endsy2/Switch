import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:switch_driver/money.dart';
import 'package:switch_driver/session.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'apply_test.dart' show tapOn;
import 'fake_backend.dart';
import 'meetings_test.dart' show FakeLauncher;

const fast = {
  'id': 'fast-id',
  'name': 'Fast EV',
  'address': 'Street 271, Phnom Penh',
  'latitude': 11.562108,
  'longitude': 104.916012,
  'power_kw': 60,
  'ccs2_ports': 4,
  'gbt_ports': 1,
  'type2_ports': 0,
  'price_per_kwh': '0.3400',
  'opening_hours': 'Open 24 hours',
};
const slow = {
  'id': 'slow-id',
  'name': 'Slow EV',
  'address': 'Street 2',
  'latitude': 11,
  'longitude': 105,
  'power_kw': 7,
  'ccs2_ports': 0,
  'gbt_ports': 0,
  'type2_ports': 2,
  'price_per_kwh': null,
  'opening_hours': null,
};

/// An empty box instead of a real Google map. Remembers where the camera went.
class FakeMaps
    with MockPlatformInterfaceMixin
    implements GoogleMapsFlutterPlatform {
  final moves = <Object>[];
  double zoom = 12;

  @override
  Future<void> init(int mapId) async {}

  @override
  Future<double> getZoomLevel({required int mapId}) async => zoom;

  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) => _FakeMap(onCreated: () => onPlatformViewCreated(creationId));

  @override
  Future<void> animateCamera(
    CameraUpdate cameraUpdate, {
    required int mapId,
  }) async => moves.add(cameraUpdate.toJson());

  @override
  Future<void> animateCameraWithConfiguration(
    CameraUpdate cameraUpdate,
    CameraUpdateAnimationConfiguration configuration, {
    required int mapId,
  }) async => moves.add(cameraUpdate.toJson());

  @override
  void dispose({required int mapId}) {}

  /// Everything else: events like onMarkerTap never come, and updates do nothing.
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      '${invocation.memberName}'.contains('"on')
      ? const Stream<Never>.empty()
      : Future<void>.value();
}

class _FakeMap extends StatefulWidget {
  const _FakeMap({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_FakeMap> createState() => _FakeMapState();
}

class _FakeMapState extends State<_FakeMap> {
  @override
  void initState() {
    super.initState();
    scheduleMicrotask(widget.onCreated);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class FakeLocation extends GeolocatorPlatform with MockPlatformInterfaceMixin {
  LocationPermission permission = .denied;

  /// What the driver taps when the phone asks.
  LocationPermission answer = .whileInUse;
  bool isOn = true;
  int questions = 0;

  static final here = Position(
    latitude: 11.55,
    longitude: 104.91,
    timestamp: DateTime(2026),
    accuracy: 1,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    questions++;
    return permission = answer;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => isOn;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => here;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => here;
}

void main() {
  late FakeMaps maps;
  late FakeLocation location;
  late FakeLauncher launcher;
  late List<Map<String, Object?>> stations;
  late bool online;

  setUp(() {
    GoogleMapsFlutterPlatform.instance = maps = FakeMaps();
    GeolocatorPlatform.instance = location = FakeLocation();
    UrlLauncherPlatform.instance = launcher = FakeLauncher();
    stations = [fast, slow];
    online = true;
  });

  Future<void> openCharging(WidgetTester tester) async {
    await openApp(
      tester,
      savedToken: 'good-token',
      handler: (request) async {
        if (request.url.path != '/driver/charging-stations') {
          return backend(request);
        }
        if (!online) throw http.ClientException('offline');
        expect(request.headers['Authorization'], 'Bearer good-token');
        return http.Response(jsonEncode(stations), 200);
      },
    );
    await tapOn(tester, find.text('Charging'));
  }

  GoogleMap map(WidgetTester tester) => tester.widget(find.byType(GoogleMap));

  Future<void> tapPin(WidgetTester tester, String id) async {
    map(tester).markers.firstWhere((pin) => pin.markerId.value == id).onTap!();
    await tester.pumpAndSettle();
  }

  testWidgets('every station has a pin that opens its card', (tester) async {
    await openCharging(tester);
    expect(
      {for (final pin in map(tester).markers) pin.markerId.value: pin.position},
      {
        'fast-id': const LatLng(11.562108, 104.916012),
        'slow-id': const LatLng(11, 105),
      },
    );
    expect(find.text('Directions'), findsNothing);

    await tapPin(tester, 'fast-id');
    for (final text in [
      'Fast EV',
      'Street 271, Phnom Penh',
      '60 kW',
      r'$0.34/kWh',
      'CCS2 × 4\nGB/T × 1',
      'Open 24 hours',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tapOn(tester, find.text('Directions'));
    final address = Uri.parse(launcher.opened.single);
    expect(address.path, '/maps/dir/');
    expect(address.queryParameters['destination'], '11.562108,104.916012');

    // Another pin replaces the card, and tapping next to the pins closes it.
    await tapPin(tester, 'slow-id');
    expect(find.text('Fast EV'), findsNothing);
    expect(find.text('7 kW'), findsOneWidget);
    expect(find.text('Type 2 × 2'), findsOneWidget);
    // This one didn't tell us.
    expect(find.text('Price'), findsNothing);
    expect(find.text('Hours'), findsNothing);
    map(tester).onTap!(const LatLng(0, 0));
    await tester.pumpAndSettle();
    expect(find.text('Directions'), findsNothing);
  });

  testWidgets('the pins show the power, and the chosen one looks different', (
    tester,
  ) async {
    await openCharging(tester);
    BitmapDescriptor icon(String id) =>
        map(tester).markers.firstWhere((pin) => pin.markerId.value == id).icon;

    // Drawing a picture takes real time, which tests normally skip.
    for (var i = 0; i < 100 && icon('fast-id') is! BytesMapBitmap; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    Uint8List picture(String id) => (icon(id) as BytesMapBitmap).byteData;
    final before = picture('fast-id');
    expect(before, isNot(picture('slow-id')));

    await tapPin(tester, 'fast-id');
    expect(picture('fast-id'), isNot(before));
  });

  testWidgets('a tapped pin moves to the middle above the card, 30% closer', (
    tester,
  ) async {
    await openCharging(tester);
    await tapPin(tester, 'fast-id');

    final [_, camera as Map] = maps.moves.single as List;
    final [latitude as double, longitude] = camera['target'] as List;
    final zoom = camera['zoom'] as double;
    // +1 is twice as close.
    expect(pow(2, zoom - 12), closeTo(1.3, 0.001));
    expect(longitude, 104.916012);

    // How far the pin is above the middle of the map, on the driver's screen.
    double y(double latitude) =>
        log(tan(pi / 4 + latitude * pi / 360)) / (2 * pi) * 256 * pow(2, zoom);
    final screen = tester.getRect(find.byType(GoogleMap));
    final pinY = screen.center.dy - (y(11.562108) - y(latitude));
    final cardTop = tester
        .getRect(
          find
              .ancestor(
                of: find.text('Fast EV'),
                matching: find.byType(Material),
              )
              .first,
        )
        .top;
    expect(pinY, closeTo((screen.top + cardTop) / 2, 0.5));
  });

  testWidgets('closing the card zooms back to how it was', (tester) async {
    await openCharging(tester);
    await tapPin(tester, 'fast-id');
    // Another pin moves the map, but doesn't zoom in even more.
    final [_, first as Map] = maps.moves.single as List;
    maps.zoom = first['zoom'] as double;
    await tapPin(tester, 'slow-id');
    final [_, second as Map] = maps.moves.last as List;
    expect(second['zoom'], first['zoom']);

    map(tester).onTap!(const LatLng(0, 0));
    await tester.pumpAndSettle();
    expect(maps.moves.last, ['zoomTo', 12.0]);

    // Nothing is open anymore, so another tap does nothing.
    map(tester).onTap!(const LatLng(0, 0));
    await tester.pumpAndSettle();
    expect(maps.moves, hasLength(3));
  });

  testWidgets('a driver who zoomed themselves stays there', (tester) async {
    await openCharging(tester);
    await tapPin(tester, 'fast-id');
    maps.zoom = 16;
    await tapPin(tester, 'slow-id');
    final [_, camera as Map] = maps.moves.last as List;
    expect(camera['zoom'], 16);

    map(tester).onTap!(const LatLng(0, 0));
    await tester.pumpAndSettle();
    expect(maps.moves, hasLength(2));
    expect(find.text('Directions'), findsNothing);
  });

  testWidgets('no stations yet', (tester) async {
    stations = [];
    await openCharging(tester);
    expect(map(tester).markers, isEmpty);
    expect(find.textContaining('No stations yet'), findsOneWidget);
  });

  testWidgets('without internet the driver can try again', (tester) async {
    online = false;
    await openCharging(tester);
    expect(find.text(unreachableMessage), findsOneWidget);

    online = true;
    await tapOn(tester, find.text('Try again'));
    expect(map(tester).markers, hasLength(2));
  });

  testWidgets('the phone only asks for the location after the button', (
    tester,
  ) async {
    await openCharging(tester);
    expect(location.questions, 0);
    expect(map(tester).myLocationEnabled, isFalse);
    expect(maps.moves, isEmpty);

    await tapOn(tester, find.byTooltip('Go to my location'));
    expect(location.questions, 1);
    expect(map(tester).myLocationEnabled, isTrue);
    expect('${maps.moves.single}', contains('11.55, 104.91'));
  });

  testWidgets('a driver who allowed it before starts at their location', (
    tester,
  ) async {
    location.permission = .whileInUse;
    await openCharging(tester);

    expect(location.questions, 0);
    expect(map(tester).myLocationEnabled, isTrue);
    expect(maps.moves, hasLength(1));
  });

  for (final (answer, isOn, message) in <(LocationPermission, bool, String?)>[
    (.denied, true, null),
    (.deniedForever, true, 'Allow location for Switch'),
    (.whileInUse, false, 'Turn on location'),
  ]) {
    testWidgets('the map still works with location ${answer.name}, on: $isOn', (
      tester,
    ) async {
      location
        ..answer = answer
        ..isOn = isOn;
      await openCharging(tester);
      await tapOn(tester, find.byTooltip('Go to my location'));

      expect(maps.moves, isEmpty);
      expect(
        find.byType(SnackBar),
        message == null ? findsNothing : findsOneWidget,
      );
      if (message != null) expect(find.textContaining(message), findsOneWidget);
      await tapPin(tester, 'fast-id');
      expect(find.text('Fast EV'), findsOneWidget);
    });
  }

  test('prices keep at least two decimals', () {
    expect(perKwh('0.3400'), r'$0.34/kWh');
    expect(perKwh('0.3000'), r'$0.30/kWh');
    expect(perKwh('0.3375'), r'$0.3375/kWh');
    expect(perKwh('1.0000'), r'$1.00/kWh');
  });
}
