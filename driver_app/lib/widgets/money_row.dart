import 'package:material_ui/material_ui.dart';

import '../money.dart';

/// A label on the left and an amount on the right.
class MoneyRow extends StatelessWidget {
  const MoneyRow(this.label, this.amount, {super.key, this.color});

  final String label;

  /// Like "$183/month".
  final String amount;

  /// Of the amount. Normally black.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(child: Text(label)),
        Text(
          amount,
          style: TextStyle(color: color, fontWeight: .w600),
        ),
      ],
    );
  }
}

/// What a loan costs each month, like "$251/month" with a big $251.
class BigPayment extends StatelessWidget {
  const BigPayment(this.dollars, {super.key});

  final int dollars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        text: formatDollars('$dollars'),
        children: [
          TextSpan(
            text: '/month',
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 16,
              fontWeight: .w600,
            ),
          ),
        ],
      ),
      style: theme.textTheme.headlineMedium,
    );
  }
}
