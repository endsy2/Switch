import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:switch_driver/session.dart';
import 'package:switch_driver/widgets/grey_box.dart';

import 'apply_test.dart' show openApplyPageWith, tapOn;
import 'fake_backend.dart';

const link = 'I have an invite code';

/// A pretend backend where Sok's code is K7M4P.
class InviteBackend {
  InviteBackend({
    this.hasEv = false,
    this.hasAnswered = true,
    this.status = 200,
  });

  final bool hasEv;

  /// If not, the app opens the onboarding.
  final bool hasAnswered;

  /// What the backend answers when a code is added.
  int status;
  bool online = true;
  bool savedBefore = false;
  String? invitedBy;
  final codes = <Object?>[];

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    final driver = {
      'full_name': 'Dara',
      'phone': '+85512345678',
      'has_ev': hasEv,
      'fuel_per_day': hasAnswered ? '12.00' : null,
      'km_per_day': hasAnswered ? 120 : null,
    };
    Map<String, Object?> me() => {
      ...driver,
      'invited_by': invitedBy == null ? null : {'full_name': invitedBy},
    };
    switch (request.url.path) {
      case '/driver/me':
        return http.Response(jsonEncode(me()), 200);
      case '/driver/invite-code' when request.method == 'POST':
        codes.add((jsonDecode(request.body) as Map<String, dynamic>)['code']);
        if (status == 200 || savedBefore) invitedBy = 'Sok';
        return http.Response(jsonEncode(me()), status);
      case '/driver/invites':
        return http.Response(
          jsonEncode({
            'code': 'K7M4P',
            'dollars_per_friend': 50,
            'used_code': 3,
            'got_loan': 1,
          }),
          hasEv ? 200 : 403,
        );
    }
    return backend(request);
  }
}

/// Remembers what was shared, instead of opening the phone's menu.
class FakeShare extends SharePlatform with MockPlatformInterfaceMixin {
  final texts = <String?>[];

  @override
  Future<ShareResult> share(ShareParams params) async {
    texts.add(params.text);
    return ShareResult.unavailable;
  }
}

Future<void> open(WidgetTester tester, InviteBackend server) =>
    openApp(tester, savedToken: 'good-token', handler: server.call);

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

final codeBox = find.descendant(
  of: find.byType(AlertDialog),
  matching: find.byType(TextField),
);

Future<void> addCode(WidgetTester tester, String code) async {
  await tester.enterText(codeBox, code);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text('Add')),
  );
  await tester.pumpAndSettle();
}

/// Opens the Apply page and taps "I have an invite code".
Future<void> openPopup(WidgetTester tester, InviteBackend server) async {
  await openApplyPageWith(tester, server.call);
  await tapOn(tester, find.text(link));
}

void main() {
  testWidgets('a new driver adds a code just before they apply', (
    tester,
  ) async {
    final server = InviteBackend();
    await openApplyPageWith(tester, server.call);
    await tapOn(tester, find.byType(Checkbox));
    expect(
      tester.getCenter(find.text(link)).dy,
      lessThan(tester.getCenter(find.text('Send application')).dy),
    );
    await tapOn(tester, find.text(link));
    await addCode(tester, ' k7m4p ');

    expect(server.codes, ['k7m4p']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Invited by Sok'), findsOneWidget);
    // Only one code.
    expect(find.text(link), findsNothing);
    // The box they ticked is still ticked.
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    // Opening the app again still shows it.
    await tester.pumpWidget(const SizedBox());
    await openApplyPageWith(tester, server.call);
    expect(find.text('Invited by Sok'), findsOneWidget);
  });

  testWidgets('the first page does not ask for a code', (tester) async {
    await open(tester, InviteBackend(hasAnswered: false));
    expect(find.text('See my savings'), findsOneWidget);
    expect(find.text(link), findsNothing);
  });

  testWidgets('a driver with an EV is not asked for a code', (tester) async {
    await openApplyPageWith(tester, InviteBackend(hasEv: true).call);
    expect(find.text('Send application'), findsOneWidget);
    expect(find.text(link), findsNothing);
  });

  testWidgets('Cancel and an empty code send nothing', (tester) async {
    final server = InviteBackend();
    await openPopup(tester, server);
    await addCode(tester, '  ');
    expect(find.text("Enter your friend's code."), findsOneWidget);

    await tap(tester, 'Cancel');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(link), findsOneWidget);
    expect(server.codes, isEmpty);
  });

  testWidgets('a wrong code says why, and can be tried again', (tester) async {
    final server = InviteBackend();
    await openPopup(tester, server);

    for (final (status, message) in [
      (400, "You can't use your own code."),
      (403, 'Codes are only for drivers without an EV.'),
      (404, "We can't find this code. Check it and try again."),
      (422, "We can't find this code. Check it and try again."),
      (500, unreachableMessage),
    ]) {
      server.status = status;
      await addCode(tester, 'AAAAA');
      expect(find.text(message), findsOneWidget, reason: '$status');
    }
    server.online = false;
    await addCode(tester, 'AAAAA');
    expect(find.text(unreachableMessage), findsOneWidget);

    server
      ..online = true
      ..status = 200;
    await addCode(tester, 'K7M4P');
    expect(find.text('Invited by Sok'), findsOneWidget);
  });

  testWidgets('a code that was already saved shows who invited them', (
    tester,
  ) async {
    final server = InviteBackend(status: 409)..savedBefore = true;
    await openPopup(tester, server);
    await addCode(tester, 'K7M4P');
    expect(find.text('You already added a code.'), findsOneWidget);

    await tap(tester, 'Cancel');
    expect(find.text('Invited by Sok'), findsOneWidget);
    expect(find.text(link), findsNothing);
  });

  testWidgets('a login that stopped working closes the popup', (tester) async {
    await openPopup(tester, InviteBackend(status: 401));
    await addCode(tester, 'K7M4P');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('a driver with an EV shares their code', (tester) async {
    final share = FakeShare();
    final before = SharePlatform.instance;
    SharePlatform.instance = share;
    addTearDown(() => SharePlatform.instance = before);

    await open(tester, InviteBackend(hasEv: true));
    await tap(tester, 'Me');
    await tap(tester, 'Invite a friend');

    expect(find.text(r'$50'), findsOneWidget);
    expect(find.text('for each friend who gets an EV loan'), findsOneWidget);
    expect(find.text('K7M4P'), findsOneWidget);
    for (final (label, count) in [
      ('Used your code', '3'),
      ('Got an EV loan', '1'),
    ]) {
      final box = find.widgetWithText(GreyBox, label);
      expect(
        find.descendant(of: box, matching: find.text(count)),
        findsOneWidget,
        reason: label,
      );
    }

    await tap(tester, 'Share');
    expect(share.texts.single, contains('K7M4P'));
  });

  testWidgets('without an EV there is no Invite a friend', (tester) async {
    await openApp(tester, savedToken: 'good-token');
    await tap(tester, 'Me');
    expect(find.text('My rewards'), findsOneWidget);
    expect(find.text('Invite a friend'), findsNothing);
  });

  testWidgets('without internet the invites can be tried again', (
    tester,
  ) async {
    final server = InviteBackend(hasEv: true);
    await open(tester, server);
    await tap(tester, 'Me');
    server.online = false;
    await tap(tester, 'Invite a friend');
    expect(find.text(unreachableMessage), findsOneWidget);

    server.online = true;
    await tap(tester, 'Try again');
    expect(find.text('K7M4P'), findsOneWidget);
  });
}
