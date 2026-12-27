import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../theme.dart';
import 'open_link.dart';

/// Everything about one charging station, and how to get there. Used under the map
/// and in the list.
class StationDetails extends StatelessWidget {
  const StationDetails({super.key, required this.station});

  final ChargingStation station;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = station.pricePerKwh;
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    station.name,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 19),
                  ),
                  Text(
                    station.address,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            _Power(station.powerKw),
          ],
        ),
        Row(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            if (price != null) _Fact('Price', perKwh(price)),
            _Fact(
              'Plugs',
              [
                for (final MapEntry(key: plug, value: count)
                    in station.ports.entries)
                  '$plug × $count',
              ].join('\n'),
            ),
            if (station.openingHours case final hours?) _Fact('Hours', hours),
          ],
        ),
        FilledButton.icon(
          onPressed: () => openLink(
            context,
            Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'destination': '${station.latitude},${station.longitude}',
            }),
            googleMapsError,
          ),
          icon: const Icon(Icons.directions),
          label: const Text('Directions'),
        ),
      ],
    );
  }
}

/// "60 kW" on green. A higher number charges faster.
class _Power extends StatelessWidget {
  const _Power(this.kw);

  final int kw;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: brandColor, borderRadius: .circular(12)),
      child: Text.rich(
        TextSpan(
          text: '$kw',
          style: const TextStyle(fontSize: 21, fontWeight: .w700),
          children: const [
            TextSpan(
              text: ' kW',
              style: TextStyle(fontSize: 15, fontWeight: .w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small grey name with its value below. All of them are equally wide.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
          ),
          Text(value, style: const TextStyle(fontWeight: .w600)),
        ],
      ),
    );
  }
}
