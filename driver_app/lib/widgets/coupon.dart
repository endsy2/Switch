import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../theme.dart';

/// "20% off, up to $2", or "$1.50 off"
String discountName(Discount discount) => switch (discount.max) {
  final max? => '${_amount(discount)} off, up to ${formatDollars(max)}',
  null => '${_amount(discount)} off',
};

/// "20%" or "$1.50"
String _amount(Discount discount) => switch (discount.type) {
  .percent => '${double.parse(discount.amount).round()}%',
  .dollars => formatDollars(discount.amount),
};

/// A coupon: what the driver gets on the left, and [child] on the right.
class Coupon extends StatelessWidget {
  const Coupon({
    super.key,
    required this.discount,
    this.color = boxColor,
    required this.child,
  });

  final Discount discount;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(color: color, borderRadius: .circular(18)),
      // Makes both sides and the line between them equally high.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            SizedBox(width: 100, child: _Reward(discount)),
            CustomPaint(
              size: const .fromWidth(18),
              painter: _TearLine(Theme.of(context).colorScheme.surface),
            ),
            Expanded(
              child: Padding(
                padding: const .fromLTRB(6, 16, 16, 16),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "20%" and "off one charge, up to $2", or "$1.50" and "off one charge"
class _Reward extends StatelessWidget {
  const _Reward(this.discount);

  final Discount discount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const .fromLTRB(12, 16, 0, 16),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          FittedBox(
            fit: .scaleDown,
            child: Text(
              _amount(discount),
              style: theme.textTheme.displaySmall?.copyWith(fontSize: 32),
            ),
          ),
          Text(
            switch (discount.max) {
              final max? => 'off one charge, up to ${formatDollars(max)}',
              null => 'off one charge',
            },
            textAlign: .center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Where you would tear a paper coupon: small dashes, and half a circle cut out of
/// the top and the bottom.
class _TearLine extends CustomPainter {
  const _TearLine(this.pageColor);

  /// The colour behind the coupon.
  final Color pageColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = pageColor
      ..strokeWidth = 2;
    final middle = size.width / 2;
    canvas.drawCircle(Offset(middle, 0), middle, paint);
    canvas.drawCircle(Offset(middle, size.height), middle, paint);
    for (var y = middle + 5; y < size.height - middle - 5; y += 10) {
      canvas.drawLine(Offset(middle, y), Offset(middle, y + 5), paint);
    }
  }

  @override
  bool shouldRepaint(_TearLine old) => old.pageColor != pageColor;
}
