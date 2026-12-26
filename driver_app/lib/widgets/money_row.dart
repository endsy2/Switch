import 'package:material_ui/material_ui.dart';

/// A label on the left and an amount on the right.
class MoneyRow extends StatelessWidget {
  const MoneyRow(this.label, this.amount, {super.key, this.style});

  final String label;

  /// Like "$183/month".
  final String amount;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(child: Text(label, style: style)),
        Text(amount, style: style),
      ],
    );
  }
}
