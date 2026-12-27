import 'package:material_ui/material_ui.dart';

import '../api.dart';

/// A car's picture, or an icon if it has none or it can't be loaded.
class CarPhoto extends StatelessWidget {
  const CarPhoto({super.key, required this.photo, required this.name});

  final String? photo;
  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = Center(
      // Fits big and small pictures.
      child: FractionallySizedBox(
        heightFactor: 0.4,
        child: FittedBox(
          child: Icon(Icons.directions_car, color: colors.onSurfaceVariant),
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: switch (photo) {
          null => icon,
          final photo => Image.network(
            Api.photoUrl(photo),
            fit: .cover,
            semanticLabel: name,
            errorBuilder: (_, _, _) => icon,
          ),
        },
      ),
    );
  }
}
