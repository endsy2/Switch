import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/station_details.dart';
import '../widgets/station_map.dart';
import '../widgets/try_again.dart';

/// The Charging tab: the stations on a map, or in a list to compare them.
class ChargingScreen extends StatefulWidget {
  const ChargingScreen({super.key, required this.session});

  final Session session;

  @override
  State<ChargingScreen> createState() => _ChargingScreenState();
}

class _ChargingScreenState extends State<ChargingScreen> {
  /// The Google key only works in the Android app. The browser version, which is only
  /// for testing, has just the list.
  static final _hasMap = !kIsWeb && defaultTargetPlatform == .android;

  late bool _showMap = _hasMap;
  late Future<List<ChargingStation>> _stations = _load();

  Future<List<ChargingStation>> _load() =>
      widget.session.call(widget.session.api.chargingStations);

  Future<void> _reload() async {
    final stations = _load();
    // Needs { }: setState doesn't accept a function that returns a Future.
    setState(() {
      _stations = stations;
    });
    // Keeps the pull-to-refresh circle until the answer is here.
    await stations.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _stations,
      builder: (context, snapshot) {
        // While refreshing, the stations already on screen stay visible.
        if (snapshot.connectionState != .done && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return TryAgain(onPressed: _reload);
        final stations = snapshot.requireData;
        return Column(
          children: [
            if (_hasMap)
              Padding(
                padding: const .fromLTRB(16, 0, 16, 8),
                child: SegmentedButton(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.map),
                      label: Text('Map'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.list),
                      label: Text('List'),
                    ),
                  ],
                  selected: {_showMap},
                  showSelectedIcon: false,
                  // Makes both sides equally wide.
                  expandedInsets: .zero,
                  style: SegmentedButton.styleFrom(
                    backgroundColor: boxColor,
                    foregroundColor: inkColor,
                    side: .none,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(borderRadius: .circular(14)),
                    textStyle: const TextStyle(fontWeight: .w600),
                  ),
                  onSelectionChanged: (choice) =>
                      setState(() => _showMap = choice.single),
                ),
              ),
            Expanded(
              child: _showMap
                  ? StationMap(stations: stations)
                  : _StationList(stations: stations, onRefresh: _reload),
            ),
          ],
        );
      },
    );
  }
}

class _StationList extends StatelessWidget {
  const _StationList({required this.stations, required this.onRefresh});

  final List<ChargingStation> stations;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const .all(16),
        // Pulling down also works when the list is short.
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (stations.isEmpty)
            const Padding(
              padding: .all(24),
              child: Text(
                'No stations yet. Check back soon.',
                textAlign: .center,
              ),
            ),
          for (final station in stations)
            Padding(
              padding: const .only(bottom: 16),
              child: Card(
                margin: .zero,
                child: Padding(
                  padding: const .all(16),
                  child: StationDetails(station: station),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
