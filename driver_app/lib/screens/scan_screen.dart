import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme.dart';
import '../widgets/open_link.dart';

/// The stations' websites that we know. For testing, change it with
/// --dart-define=STATION_PAGE=...
const _stationPages = [
  String.fromEnvironment(
    'STATION_PAGE',
    // PRETEND: only for the demo. Real stations get their own line here.
    defaultValue: 'https://switch.komnottra.org/demo-station/',
  ),
];

/// Whether this QR code is from a station. Someone can put a sticker with their own
/// QR code on a charger, and that page could steal money or passwords.
bool isStationPage(Uri link) => _stationPages.any('$link'.startsWith);

/// The Scan tab: reads the QR code on a charger, and opens the station's page.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  /// The camera sees the same code many times a second. This one was handled already.
  String? _inView;
  Timer? _outOfView;

  /// The last station page that was opened.
  String? _opened;
  bool _isWrongCode = false;

  /// A new key starts the camera again, and asks for permission again.
  Key _camera = UniqueKey();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // The phone may still point at the charger when the driver comes back from the
      // station's page. That shouldn't open the page again.
      onResume: () {
        if (_opened case final code?) _remember(code);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _outOfView?.cancel();
    super.dispose();
  }

  void _remember(String code) {
    _inView = code;
    _outOfView?.cancel();
    _outOfView = Timer(const Duration(seconds: 3), () {
      _inView = null;
      if (_isWrongCode) setState(() => _isWrongCode = false);
    });
  }

  void _onDetect(BarcodeCapture capture) {
    final codes = [
      for (final barcode in capture.barcodes)
        if (barcode.format == .qrCode) ?barcode.rawValue,
    ];
    if (!mounted || codes.isEmpty) return;

    bool isStation(String code) => switch (Uri.tryParse(code)) {
      final link? => isStationPage(link),
      null => false,
    };
    final code = codes.firstWhere(isStation, orElse: () => codes.first);
    final isNew = code != _inView;
    _remember(code);
    // Not behind the pop-up to pay.
    if (!isNew || !(ModalRoute.of(context)?.isCurrent ?? true)) return;

    final isWrong = !isStation(code);
    if (isWrong != _isWrongCode) setState(() => _isWrongCode = isWrong);
    if (isWrong) return;
    _opened = code;
    openLink(context, Uri.parse(code), "Couldn't open the station's page.");
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      key: _camera,
      onDetect: _onDetect,
      overlayBuilder: (_, _) => _Overlay(isWrongCode: _isWrongCode),
      errorBuilder: (_, error) => _NoCamera(
        isRefused: error.errorCode == .permissionDenied,
        onTryAgain: () => setState(() => _camera = UniqueKey()),
      ),
    );
  }
}

/// On top of the camera: 4 green corners, and what to do.
class _Overlay extends StatelessWidget {
  const _Overlay({required this.isWrongCode});

  final bool isWrongCode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .all(20),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: .min,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: const AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(painter: _Corners()),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const .symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    // Easy to read, also in front of something white.
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: .circular(14),
                  ),
                  child: const Text(
                    'Point the camera at the QR code on the charger',
                    textAlign: .center,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
          if (isWrongCode)
            const Align(alignment: .bottomCenter, child: _WrongCode()),
        ],
      ),
    );
  }
}

class _WrongCode extends StatelessWidget {
  const _WrongCode();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const .all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: .circular(14),
      ),
      child: Text(
        "This is not a charging station's QR code.",
        textAlign: .center,
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
          fontWeight: .w600,
        ),
      ),
    );
  }
}

class _Corners extends CustomPainter {
  const _Corners();

  @override
  void paint(Canvas canvas, Size size) {
    const length = 44.0;
    const radius = Radius.circular(16);
    final paint = Paint()
      ..color = brandColor
      ..style = .stroke
      ..strokeWidth = 5
      ..strokeCap = .round;
    // The top left corner, 4 times, each time turned a quarter.
    final corner = Path()
      ..moveTo(0, length)
      ..lineTo(0, radius.y)
      ..arcToPoint(Offset(radius.x, 0), radius: radius)
      ..lineTo(length, 0);
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(corner, paint);
      canvas.translate(size.width, 0);
      canvas.rotate(pi / 2);
    }
  }

  @override
  bool shouldRepaint(_Corners old) => false;
}

/// The driver said no to the camera, or this phone can't open it.
class _NoCamera extends StatelessWidget {
  const _NoCamera({required this.isRefused, required this.onTryAgain});

  final bool isRefused;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const .all(24),
        child: Column(
          mainAxisSize: .min,
          spacing: 16,
          children: [
            Text(
              isRefused
                  ? "To scan, allow the camera in your phone's settings."
                  : "Can't open the camera.",
              textAlign: .center,
            ),
            FilledButton(onPressed: onTryAgain, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
