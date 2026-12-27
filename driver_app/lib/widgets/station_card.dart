import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import 'open_link.dart';

/// Everything about one charging station, and how to get there. Used under the map
/// and in the list.
class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.station});

  final ChargingStation station;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = station.pricePerKwh;
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: 4,
          children: [
            Text(station.name, style: theme.textTheme.titleMedium),
            Text(station.address),
            Text(
              [
                'Up to ${station.powerKw} kW',
                if (price != null) perKwh(price),
              ].join(' · '),
              style: const TextStyle(fontWeight: .bold),
            ),
            Text(
              [
                for (final MapEntry(key: plug, value: count)
                    in station.ports.entries)
                  '$plug × $count',
              ].join(' · '),
            ),
            if (station.openingHours case final hours?) Text(hours),
            const SizedBox(height: 4),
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
        ),
      ),
    );
  }
}
