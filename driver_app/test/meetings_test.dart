import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:switch_driver/widgets/meeting_details.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'applications_test.dart' show ApplicationsBackend, application, open;
import 'applications_test.dart' as applications show openList, redNumbers;
import 'apply_test.dart' show tapOn;

const branch = {
  'id': 'branch-id',
  'name': 'Toul Kork',
  'address': 'Street 315, Phnom Penh',
  'phone': '+85523123456',
  'maps_url': 'https://maps.app.goo.gl/abc123',
};

/// Remembers what the app opened, instead of really opening it.
class FakeLauncher extends UrlLauncherPlatform {
  final opened = <String>[];
  bool works = true;
  bool crashes = false;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    expect(options.mode, PreferredLaunchMode.externalApplication);
    if (crashes) throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
    opened.add(url);
    return works;
  }
}

Map<String, Object?> approved({
  // 9:00 in Cambodia.
  String at = '2027-01-05T02:00:00Z',
  Map<String, Object?> place = branch,
  bool isNew = false,
}) => application(
  '1',
  status: 'approved',
  meetingAt: at,
  branch: place,
  isNew: isNew,
);

void main() {
  late FakeLauncher launcher;

  setUp(() {
    launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
  });

  testWidgets('the driver sees where and when to meet the bank', (
    tester,
  ) async {
    await open(tester, ApplicationsBackend([approved()]));
    await applications.openList(tester);

    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Tue 5 Jan 2027, 9:00'), findsOneWidget);
    expect(find.text('Toul Kork\nStreet 315, Phnom Penh'), findsOneWidget);
    // Only for approved loans without a meeting.
    expect(find.text('The bank will contact you.'), findsNothing);

    await tapOn(tester, find.text('Open in Google Maps'));
    await tapOn(tester, find.text("Can't come? Call +85523123456"));
    expect(launcher.opened, [
      'https://maps.app.goo.gl/abc123',
      'tel:+85523123456',
    ]);
  });

  testWidgets('without a link, Google Maps searches for the branch', (
    tester,
  ) async {
    final server = ApplicationsBackend([
      approved(place: {...branch, 'maps_url': null}),
    ]);
    await open(tester, server);
    await applications.openList(tester);
    await tapOn(tester, find.text('Open in Google Maps'));

    final address = Uri.parse(launcher.opened.single);
    expect(address.host, 'www.google.com');
    expect(
      address.queryParameters['query'],
      'ABA BANK Toul Kork, Street 315, Phnom Penh',
    );
  });

  testWidgets('a changed meeting shows the red number again', (tester) async {
    final server = ApplicationsBackend([approved()]);
    await open(tester, server);
    expect(applications.redNumbers(tester), isEmpty);

    server.applications = [approved(at: '2027-01-06T07:30:00Z', isNew: true)];
    await tapOn(tester, find.text('Me'));
    expect(applications.redNumbers(tester), ['1', '1']);
    await tapOn(tester, find.text('My applications'));
    expect(find.text('Wed 6 Jan 2027, 14:30'), findsOneWidget);
    expect(server.seen, ['1']);
  });

  for (final crashes in [false, true]) {
    testWidgets('a phone that cannot open Google Maps (crashes: $crashes)', (
      tester,
    ) async {
      launcher
        ..works = false
        ..crashes = crashes;
      await open(tester, ApplicationsBackend([approved()]));
      await applications.openList(tester);
      await tapOn(tester, find.text('Open in Google Maps'));

      expect(find.text("Couldn't open Google Maps."), findsOneWidget);
    });
  }

  test('days and times are easy to read', () {
    expect(
      meetingTime(DateTime.utc(2027, 1, 31, 0, 5)),
      'Sun 31 Jan 2027, 0:05',
    );
    expect(
      meetingTime(DateTime.utc(2026, 12, 28, 16)),
      'Mon 28 Dec 2026, 16:00',
    );
  });
}
