import 'package:material_ui/material_ui.dart';

import '../session.dart';

/// Shown instead of a screen's content when the backend can't be reached.
class TryAgain extends StatelessWidget {
  const TryAgain({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const .all(24),
        child: Column(
          mainAxisSize: .min,
          spacing: 16,
          children: [
            const Text(unreachableMessage, textAlign: .center),
            FilledButton(onPressed: onPressed, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
