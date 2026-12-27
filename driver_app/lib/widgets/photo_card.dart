import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../theme.dart';
import 'car_photo.dart';

/// A big car photo with two lines of text below it, and the savings in a green label
/// on the photo. Tapping it opens something.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.car,
    required this.title,
    required this.subtitle,
    required this.savingsLabel,
    required this.savedPerMonth,
    required this.onTap,
  });

  /// The car in the photo.
  final Car car;
  final String title;
  final String subtitle;

  /// The words before the savings, like "Save about".
  final String savingsLabel;

  /// US dollars. The green label only shows above zero.
  final int savedPerMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: .circular(20),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          ClipRRect(
            borderRadius: .circular(20),
            child: Stack(
              children: [
                CarPhoto(photo: car.photo, name: car.name),
                if (savedPerMonth > 0)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Align(
                      alignment: .centerLeft,
                      child: _SavingsLabel(savingsLabel, savedPerMonth),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Save about $183/month"
class _SavingsLabel extends StatelessWidget {
  const _SavingsLabel(this.label, this.savedPerMonth);

  final String label;
  final int savedPerMonth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: brandColor, borderRadius: .circular(10)),
      child: Text.rich(
        TextSpan(
          text: '$label ',
          children: [
            TextSpan(
              text: formatDollars('$savedPerMonth'),
              style: const TextStyle(fontSize: 17, fontWeight: .w700),
            ),
            const TextSpan(text: '/month'),
          ],
        ),
        style: const TextStyle(fontWeight: .w500),
      ),
    );
  }
}
