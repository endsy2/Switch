import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Black words on Switch's green, like "Cheapest".
class GreenLabel extends StatelessWidget {
  const GreenLabel(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: brandColor, borderRadius: .circular(8)),
      child: Text(text, style: style ?? const TextStyle(fontWeight: .w600)),
    );
  }
}
