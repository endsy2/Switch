import 'package:material_ui/material_ui.dart';

import '../money.dart';
import '../theme.dart';

/// Dollars in huge numbers on green, with a line above and below, and the rest of the
/// page on white under it.
class BigNumber extends StatelessWidget {
  const BigNumber({
    super.key,
    required this.above,
    required this.dollars,
    required this.below,
    required this.children,
  });

  final String above;
  final int dollars;
  final String below;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: brandColor,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const .fromLTRB(20, 4, 20, 24),
            child: Column(
              children: [
                Text(above),
                // Smaller only if a very long number doesn't fit.
                FittedBox(
                  fit: .scaleDown,
                  child: Text(
                    formatDollars('$dollars'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 72,
                      letterSpacing: -2,
                    ),
                  ),
                ),
                Text(below, textAlign: .center),
              ],
            ),
          ),
          Container(
            padding: const .fromLTRB(20, 20, 20, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: .vertical(top: .circular(28)),
            ),
            child: Column(crossAxisAlignment: .stretch, children: children),
          ),
        ],
      ),
    );
  }
}
