import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:switch_driver/api.dart';
import 'package:switch_driver/session.dart';

import 'apply_test.dart' show openApplyPageWith, send, sentMessage, tapOn;
import 'fake_backend.dart';

/// The smallest real picture: 1 pixel.
final picture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

/// The normal pretend backend, but this driver has [documents].
class DocumentsBackend {
  DocumentsBackend([List<DocumentKind> kinds = const []])
    : documents = [
        for (final (index, kind) in kinds.indexed)
          {'id': 'old-$index', 'kind': kind.backendName},
      ];

  List<Map<String, String>> documents;
  bool online = true;
  bool loggedIn = true;

  /// If set, the backend refuses new photos with this code.
  int? refuseWith;

  /// The photos the app opened.
  final opened = <String>[];
  int _count = 0;

  Future<http.Response> call(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    final path = request.url.path;
    if (!path.startsWith('/driver/documents')) return backend(request);
    if (!loggedIn || request.headers['Authorization'] != 'Bearer good-token') {
      return http.Response('{}', 401);
    }
    if (request.method == 'POST') return _add(request);
    if (path == '/driver/documents') {
      return http.Response(jsonEncode(documents), 200);
    }
    final id = request.url.pathSegments[2];
    if (!documents.any((document) => document['id'] == id)) {
      return http.Response('{}', 404);
    }
    if (request.method == 'DELETE') {
      documents = [
        for (final document in documents)
          if (document['id'] != id) document,
      ];
      return http.Response('', 204);
    }
    opened.add(id);
    return http.Response.bytes(picture, 200);
  }

  http.Response _add(http.Request request) {
    if (refuseWith case final code?) return http.Response('{}', code);
    // The form has the photo's bytes in it, so it isn't normal text.
    final form = latin1.decode(request.bodyBytes);
    expect(form, contains(latin1.decode(picture)));
    final kind = DocumentKind.values.singleWhere(
      (kind) => form.contains('\r\n\r\n${kind.backendName}\r\n'),
    );
    final added = {'id': 'new-${++_count}', 'kind': kind.backendName};
    final replaced = documents.indexWhere(
      (document) => form.contains('\r\n\r\n${document['id']}\r\n'),
    );
    expect(form.contains('name="replaces"'), replaced >= 0);
    documents = [...documents];
    // The new photo takes the place of the old one.
    replaced < 0 ? documents.add(added) : documents[replaced] = added;
    return http.Response(jsonEncode(added), 201);
  }
}

/// A pretend camera and photo gallery.
class FakePicker extends ImagePickerPlatform {
  bool cancels = false;
  bool isBlocked = false;
  final used = <ImageSource>[];
  ImagePickerOptions? options;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    used.add(source);
    this.options = options;
    if (isBlocked) throw PlatformException(code: 'camera_access_denied');
    return cancels ? null : XFile.fromData(picture);
  }
}

late FakePicker picker;

Future<void> openDocuments(WidgetTester tester, DocumentsBackend server) async {
  await openApp(tester, savedToken: 'good-token', handler: server.call);
  await tapOn(tester, find.text('Me'));
  await tapOn(tester, find.text('My documents'));
}

Finder addButton(DocumentKind kind) => find.descendant(
  of: find.widgetWithText(ListTile, kind.label),
  matching: find.byType(FilledButton),
);

Future<void> add(
  WidgetTester tester,
  Finder button, {
  String from = 'Take a photo',
}) async {
  await tapOn(tester, button);
  await tapOn(tester, find.text(from));
}

void main() {
  setUp(() => ImagePickerPlatform.instance = picker = FakePicker());

  testWidgets('a driver adds all 4 documents', (tester) async {
    final server = DocumentsBackend();
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await tapOn(tester, find.text('Me'));
    expect(find.text('0 of 4 added'), findsOneWidget);
    await tapOn(tester, find.text('My documents'));
    expect(find.text('Up to 5 photos'), findsOneWidget);

    for (final (index, kind) in DocumentKind.values.indexed) {
      expect(find.text('$index of 4 added'), findsOneWidget);
      expect(find.text('You need all 4 to apply for a loan.'), findsOneWidget);
      for (var photo = 0; photo < kind.minPhotos; photo++) {
        await add(tester, addButton(kind));
      }
      expect(addButton(kind), findsNothing, reason: kind.label);
    }
    expect(find.text('All 4 added'), findsOneWidget);
    expect(find.text('You can apply for a loan.'), findsOneWidget);
    expect(
      [for (final document in server.documents) document['kind']],
      [for (final kind in allDocuments) kind.backendName],
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('4 of 4 added'), findsOneWidget);
  });

  testWidgets('an ID card needs both sides', (tester) async {
    final server = DocumentsBackend();
    await openDocuments(tester, server);
    expect(find.text('2 photos: front and back'), findsOneWidget);

    await add(tester, addButton(.idCard));
    expect(find.text('1 of 2 photos. Add the other side.'), findsOneWidget);
    expect(find.text('0 of 4 added'), findsOneWidget);

    // The other side can also be added next to the first photo.
    await tapOn(tester, find.text('ID card'));
    await add(tester, find.text('Add the other side'));
    expect(server.documents, hasLength(2));
    expect(find.text('Add the other side', skipOffstage: false), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 photos added'), findsOneWidget);
    expect(find.text('1 of 4 added'), findsOneWidget);
  });

  testWidgets('the photo can come from the camera or the phone', (
    tester,
  ) async {
    await openDocuments(tester, DocumentsBackend());
    await add(tester, addButton(.idCard));
    await add(tester, addButton(.idCard), from: 'Choose from phone');
    expect(picker.used, [ImageSource.camera, ImageSource.gallery]);
    // Made smaller on the phone, before uploading.
    expect(picker.options?.maxWidth, 2400);
    expect(picker.options?.maxHeight, 2400);
  });

  testWidgets('closing the camera changes nothing', (tester) async {
    final server = DocumentsBackend();
    picker.cancels = true;
    await openDocuments(tester, server);
    await add(tester, addButton(.drivingLicence));
    expect(server.documents, isEmpty);
    expect(addButton(.drivingLicence), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a blocked camera says what to do', (tester) async {
    picker.isBlocked = true;
    await openDocuments(tester, DocumentsBackend());
    await add(tester, addButton(.drivingLicence));
    expect(find.textContaining("Can't open the camera."), findsOneWidget);
  });

  for (final (code, message) in [
    (409, 'This document already has all its photos. Remove one first.'),
    (413, 'This photo is too big. Choose one under 10 MB.'),
    (422, "This photo can't be used. Try another one."),
    (500, unreachableMessage),
  ]) {
    testWidgets('a clear message when the backend answers $code', (
      tester,
    ) async {
      await openDocuments(tester, DocumentsBackend()..refuseWith = code);
      await add(tester, addButton(.drivingLicence));
      expect(find.text(message), findsOneWidget);
      expect(find.text('Add'), findsNWidgets(4));
    });
  }

  testWidgets('without internet the old photo stays', (tester) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openDocuments(tester, server);
    await tapOn(tester, find.text('Driving licence'));
    server.online = false;
    await add(tester, find.text('Replace'));
    expect(find.text(unreachableMessage), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(server.documents.single['id'], 'old-0');
  });

  testWidgets('a photo can be replaced', (tester) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openDocuments(tester, server);
    // The list itself doesn't download any photos.
    expect(server.opened, isEmpty);
    await tapOn(tester, find.text('Driving licence'));
    expect(server.opened, ['old-0']);

    await add(tester, find.text('Replace'));
    expect(server.opened, ['old-0', 'new-1']);
    expect(find.byType(Image), findsOneWidget);
    expect(server.documents.single['id'], 'new-1');
  });

  testWidgets('one side of the ID card can be replaced', (tester) async {
    final server = DocumentsBackend([.idCard, .idCard]);
    await openDocuments(tester, server);
    await tapOn(tester, find.text('ID card'));
    // The same two buttons under every photo, and no button to add more.
    expect(find.text('Replace'), findsNWidgets(2));
    expect(find.text('Remove'), findsNWidgets(2));
    expect(find.byType(FilledButton), findsNothing);

    // Twice: the new photo is still the first one.
    await add(tester, find.text('Replace').first);
    await add(tester, find.text('Replace').first);
    expect([for (final d in server.documents) d['id']], ['new-2', 'old-1']);
    expect(find.byType(Image), findsNWidgets(2));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 photos added'), findsOneWidget);
  });

  testWidgets('removing a photo asks first', (tester) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openDocuments(tester, server);
    await tapOn(tester, find.text('Driving licence'));
    await tapOn(tester, find.text('Remove'));
    await tapOn(tester, find.text('Keep it'));
    expect(server.documents, hasLength(1));

    await tapOn(tester, find.text('Remove'));
    await tapOn(tester, find.text('Remove').last);
    expect(server.documents, isEmpty);
    expect(find.text('No photo yet.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(addButton(.drivingLicence), findsOneWidget);
  });

  testWidgets('a family book can have 5 photos', (tester) async {
    final server = DocumentsBackend(List.filled(4, .addressProof));
    await openDocuments(tester, server);
    expect(find.text('4 photos added'), findsOneWidget);
    await tapOn(tester, find.text('Family book or proof of address'));

    final another = find.text('Add another photo');
    await tester.scrollUntilVisible(another, 300);
    await tester.pumpAndSettle();
    await add(tester, another);
    expect(server.documents, hasLength(5));
    expect(find.text('Add another photo', skipOffstage: false), findsNothing);
  });

  testWidgets('a photo that does not open can be tried again', (tester) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openDocuments(tester, server);
    server.online = false;
    await tapOn(tester, find.text('Driving licence'));
    expect(find.text("Can't open this photo right now."), findsOneWidget);

    server.online = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('without internet the list can be tried again', (tester) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    server.online = false;
    await tapOn(tester, find.text('Me'));
    await tapOn(tester, find.text('My documents'));
    expect(find.text(unreachableMessage), findsOneWidget);

    server.online = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.text('1 of 4 added'), findsOneWidget);
  });

  testWidgets('a login that stopped working shows the login screen', (
    tester,
  ) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openDocuments(tester, server);
    await tapOn(tester, find.text('Driving licence'));
    server.loggedIn = false;
    await add(tester, find.text('Replace'));
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  /// Grey buttons can't be tapped.
  bool canSend(WidgetTester tester) => tester
      .widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Send application',
          skipOffstage: false,
        ),
      )
      .enabled;

  testWidgets('missing documents can be added while applying', (tester) async {
    // Only one side of the ID card.
    final server = DocumentsBackend([.idCard, .grabIncome, .addressProof]);
    await openApplyPageWith(tester, server.call);
    await tapOn(tester, find.byType(Checkbox));
    expect(find.text('Add 2 more before you can apply.'), findsOneWidget);
    expect(canSend(tester), isFalse);

    await add(tester, addButton(.drivingLicence));
    expect(find.text('Add 1 more before you can apply.'), findsOneWidget);
    expect(find.text('1 of 2 photos. Add the other side.'), findsOneWidget);
    expect(canSend(tester), isFalse);

    await add(tester, addButton(.idCard));
    expect(find.text('All 4 added'), findsOneWidget);
    // The added ones stay on the page.
    for (final kind in DocumentKind.values) {
      expect(find.text(kind.label), findsOneWidget);
    }
    // The box they ticked before is still ticked.
    await send(tester);
    expect(find.text(sentMessage), findsOneWidget);
  });

  testWidgets('added documents can be changed while applying', (tester) async {
    final server = DocumentsBackend(allDocuments);
    await openApplyPageWith(tester, server.call);
    expect(canSend(tester), isTrue);

    await tapOn(tester, find.text('Driving licence'));
    await add(tester, find.text('Replace'));
    expect(server.documents.map((d) => d['id']), contains('new-1'));
    await tapOn(tester, find.text('Remove'));
    await tapOn(tester, find.text('Remove').last);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Apply to ABA BANK'), findsOneWidget);
    expect(find.text('Add 1 more before you can apply.'), findsOneWidget);
    expect(addButton(.drivingLicence), findsOneWidget);
    expect(canSend(tester), isFalse);
  });

  testWidgets('without internet nothing can be sent until the list loads', (
    tester,
  ) async {
    final server = DocumentsBackend(allDocuments);
    var documentsWork = false;
    await openApplyPageWith(tester, (request) {
      if (request.url.path == '/driver/documents' && !documentsWork) {
        throw http.ClientException('offline');
      }
      return server.call(request);
    });
    expect(find.text(unreachableMessage), findsOneWidget);
    expect(canSend(tester), isFalse);

    documentsWork = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.text('All 4 added'), findsOneWidget);
    expect(canSend(tester), isTrue);
  });

  testWidgets('a document removed on another phone is asked for again', (
    tester,
  ) async {
    final server = DocumentsBackend(allDocuments);
    await openApplyPageWith(
      tester,
      (request) async =>
          request.url.path == '/driver/loan-applications' &&
              request.method == 'POST'
          ? http.Response('{}', 400)
          : await server.call(request),
    );
    await tapOn(tester, find.byType(Checkbox));
    server.documents = server.documents.sublist(1);
    await send(tester);

    expect(
      find.text('A document is missing. Add it and send again.'),
      findsOneWidget,
    );
    expect(addButton(.idCard), findsOneWidget);
    expect(canSend(tester), isFalse);
  });

  testWidgets('the next driver on this phone does not see them', (
    tester,
  ) async {
    final server = DocumentsBackend([.drivingLicence]);
    await openApp(tester, savedToken: 'good-token', handler: server.call);
    await tapOn(tester, find.text('Me'));
    expect(find.text('1 of 4 added'), findsOneWidget);
    await tapOn(tester, find.text('Log out'));

    server.documents = [];
    await tester.enterText(find.byType(TextField).first, '012 345 678');
    await tester.enterText(find.byType(TextField).last, 'right');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
    await tapOn(tester, find.text('Me'));
    expect(find.text('0 of 4 added'), findsOneWidget);
  });
}
