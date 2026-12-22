import 'package:material_ui/material_ui.dart';

/// A battery made of cells: one cell per trip, charge or plug. [filled] of [total] are on.
/// Purely visual, so always show the numbers as text beside it.
class CellBar extends StatelessWidget {
  const CellBar({
    super.key,
    required this.filled,
    required this.total,
    required this.on,
    required this.off,
    this.height = 14,
  });
  final int filled, total;
  final Color on, off;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: filled.toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      curve: Curves.easeOutQuart,
      builder: (_, value, _) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _CellPainter(value, total, on, off),
      ),
    ),
  );
}

class _CellPainter extends CustomPainter {
  _CellPainter(this.value, this.total, this.on, this.off);
  final double value;
  final int total;
  final Color on, off;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.height < 16 ? 2.0 : 3.0;
    final nub = size.height * 0.16 + 1;
    final body = size.width - nub - gap;
    final w = (body - gap * (total - 1)) / total;
    final outer = Radius.circular(size.height * 0.32);
    const inner = Radius.circular(2);
    for (var i = 0; i < total; i++) {
      final cell = RRect.fromRectAndCorners(
        Rect.fromLTWH(i * (w + gap), 0, w, size.height),
        topLeft: i == 0 ? outer : inner,
        bottomLeft: i == 0 ? outer : inner,
        topRight: i == total - 1 ? outer : inner,
        bottomRight: i == total - 1 ? outer : inner,
      );
      canvas.drawRRect(cell, Paint()..color = Color.lerp(off, on, (value - i).clamp(0, 1))!);
    }
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(body + gap, size.height * 0.28, nub, size.height * 0.44),
        topRight: Radius.circular(nub),
        bottomRight: Radius.circular(nub),
      ),
      Paint()..color = value >= total ? on : off,
    );
  }

  @override
  bool shouldRepaint(_CellPainter old) =>
      old.value != value || old.total != total || old.on != on || old.off != off;
}
