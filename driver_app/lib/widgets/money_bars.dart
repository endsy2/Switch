import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../money.dart';

/// Whole US dollars, drawn in one colour.
typedef BarPart = ({int dollars, Color color});

class MoneyBar {
  const MoneyBar(this.label, this.parts);

  final String label;

  /// Joined together, from left to right.
  final List<BarPart> parts;

  int get total => parts.fold(0, (sum, part) => sum + part.dollars);
}

/// Bars below each other, as long as their amounts, so they are easy to compare.
class MoneyBars extends StatelessWidget {
  const MoneyBars(this.bars, {super.key});

  final List<MoneyBar> bars;

  @override
  Widget build(BuildContext context) {
    // The longest bar. Never 0, because the bars are divided by it.
    final most = bars.fold(1, (most, bar) => max(most, bar.total));
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(),
        2: IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: .middle,
      children: [
        for (final bar in bars)
          TableRow(
            children: [
              Text(bar.label),
              Padding(
                padding: const .symmetric(horizontal: 12, vertical: 6),
                child: FractionallySizedBox(
                  alignment: .centerLeft,
                  widthFactor: bar.total / most,
                  child: ClipRRect(
                    borderRadius: .circular(5),
                    child: SizedBox(
                      height: 16,
                      child: Row(
                        crossAxisAlignment: .stretch,
                        children: [
                          for (final (:dollars, :color) in bar.parts)
                            // Without this, 0 dollars would still get a piece.
                            if (dollars > 0)
                              Expanded(
                                flex: dollars,
                                child: ColoredBox(color: color),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                formatDollars('${bar.total}'),
                textAlign: .end,
                style: const TextStyle(fontWeight: .w600),
              ),
            ],
          ),
      ],
    );
  }
}
