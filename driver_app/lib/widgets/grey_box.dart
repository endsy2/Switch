import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A light grey box with round corners.
class GreyBox extends StatelessWidget {
  const GreyBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .all(12),
      decoration: BoxDecoration(color: boxColor, borderRadius: .circular(12)),
      child: child,
    );
  }
}

/// Something the driver should know, with an icon in front.
class NoteBox extends StatelessWidget {
  const NoteBox({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return GreyBox(
      child: Row(
        spacing: 12,
        children: [
          Icon(icon),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
