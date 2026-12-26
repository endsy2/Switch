import 'package:material_ui/material_ui.dart';

import '../api.dart';

/// A car's picture, or an icon if it has none or it can't be loaded.
class CarPhoto extends StatelessWidget {
  const CarPhoto({super.key, required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = Icon(
      Icons.directions_car,
      size: 64,
      color: colors.onSurfaceVariant,
    );
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: switch (car.photo) {
          null => icon,
          final photo => Image.network(
            Api.photoUrl(photo),
            fit: .cover,
            semanticLabel: car.name,
            errorBuilder: (_, _, _) => icon,
          ),
        },
      ),
    );
  }
}
