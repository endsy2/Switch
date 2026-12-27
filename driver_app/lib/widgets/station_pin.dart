import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Draws a map pin with a station's power, like "⚡60", and returns it as a PNG.
/// Google Maps can't show normal widgets as pins, only pictures.
Future<Uint8List> drawStationPin(
  int powerKw, {
  required bool isSelected,
  required double pixelRatio,
}) async {
  final color = isSelected ? brandColor : inkColor;
  final fontSize = isSelected ? 18.0 : 15.0;
  // Icons are letters in a font. The bolt is drawn on its own, because next to
  // the number in one text it sits too high.
  final bolt = TextPainter(
    textDirection: .ltr,
    text: TextSpan(
      text: String.fromCharCode(Icons.bolt.codePoint),
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontFamily: Icons.bolt.fontFamily,
      ),
    ),
  )..layout();
  final number = TextPainter(
    textDirection: .ltr,
    text: TextSpan(
      text: '$powerKw',
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: .w700,
        fontFamily: 'Kantumruy Pro',
      ),
    ),
  )..layout();

  // Space around the pin for its shadow.
  const margin = 4.0;
  const pointHeight = 6.0;
  final box = Rect.fromLTWH(
    margin,
    margin,
    bolt.width + number.width + 20,
    number.height + (isSelected ? 14 : 10),
  );
  final middle = box.center.dx;
  final shape = Path()
    ..addRRect(.fromRectAndRadius(box, .circular(box.height / 2)));
  // The small point below it, exactly on the station.
  final point = Path()
    ..moveTo(middle - 6, box.bottom - 1)
    ..lineTo(middle, box.bottom + pointHeight)
    ..lineTo(middle + 6, box.bottom - 1)
    ..close();
  final pin = Path.combine(.union, shape, point);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(pixelRatio)
    ..drawShadow(pin, Colors.black, 2, false)
    ..drawPath(pin, Paint()..color = isSelected ? inkColor : Colors.white);
  final left = box.left + 10;
  bolt.paint(canvas, Offset(left, box.center.dy - bolt.height / 2));
  number.paint(
    canvas,
    Offset(left + bolt.width, box.center.dy - number.height / 2),
  );
  bolt.dispose();
  number.dispose();

  final image = await recorder.endRecording().toImage(
    ((box.right + margin) * pixelRatio).ceil(),
    // No margin below the point, so it isn't above the station.
    ((box.bottom + pointHeight) * pixelRatio).ceil(),
  );
  final png = await image.toByteData(format: .png);
  image.dispose();
  return png!.buffer.asUint8List();
}
