import 'package:material_ui/material_ui.dart';

/// Empty tab body until each tab's phase builds the real screens.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Center(child: Text(title));
}
