import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'car_photo.dart';

/// A box with a car's photo and two lines of text, plus a green line if there are
/// savings. Tapping it opens something.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.car,
    required this.title,
    required this.subtitle,
    this.savings,
    required this.onTap,
  });

  /// The car in the photo.
  final Car car;
  final String title;
  final String subtitle;

  /// Like "Save about $183/month".
  final String? savings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Card(
      margin: .zero,
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            CarPhoto(car: car),
            Padding(
              padding: const .all(16),
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle),
                  if (savings case final savings?)
                    Row(
                      spacing: 6,
                      children: [
                        Icon(Icons.favorite, size: 18, color: green),
                        Expanded(
                          child: Text(
                            savings,
                            style: TextStyle(color: green, fontWeight: .bold),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
