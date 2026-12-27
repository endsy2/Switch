import 'package:material_ui/material_ui.dart';

import 'car_photo.dart';

/// A small photo of a car with its name, and [children] in grey below the name.
class CarRow extends StatelessWidget {
  const CarRow({
    super.key,
    required this.photo,
    required this.name,
    required this.children,
  });

  final String? photo;
  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 14,
      children: [
        ClipRRect(
          borderRadius: .circular(12),
          child: SizedBox(
            width: 88,
            height: 62,
            child: CarPhoto(photo: photo, name: name),
          ),
        ),
        Expanded(
          child: DefaultTextStyle.merge(
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(name, style: theme.textTheme.titleMedium),
                ...children,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
