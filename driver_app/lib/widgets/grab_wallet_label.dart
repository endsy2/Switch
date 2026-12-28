import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// "Grab wallet" with a small "Demo" next to it, because the money isn't real yet.
class GrabWalletLabel extends StatelessWidget {
  const GrabWalletLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: .center,
      children: [
        Text(text),
        Container(
          padding: const .symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: .circular(6),
          ),
          child: const Text(
            'Demo',
            style: TextStyle(fontSize: 12, fontWeight: .w600),
          ),
        ),
      ],
    );
  }
}
