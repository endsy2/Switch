import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'station_card.dart';

/// A Google map that fills the tab, with a pin for each station.
class StationMap extends StatefulWidget {
  const StationMap({super.key, required this.stations});

  final List<ChargingStation> stations;

  @override
  State<StationMap> createState() => _StationMapState();
}

class _StationMapState extends State<StationMap> {
  static const _phnomPenh = LatLng(11.5564, 104.9282);

  GoogleMapController? _map;

  /// The pin the driver tapped.
  ChargingStation? _selected;

  /// The driver's location stays on their phone. It is never sent to Switch.
  bool _showsDriver = false;

  Future<void> _onMapCreated(GoogleMapController map) async {
    _map = map;
    // Only if they allowed it before. The question comes from the button.
    final permission = await Geolocator.checkPermission();
    if (!_isAllowed(permission) || !mounted) return;
    setState(() => _showsDriver = true);
    final position = await Geolocator.getLastKnownPosition();
    if (position != null) await _moveTo(position);
  }

  static bool _isAllowed(LocationPermission permission) =>
      permission == .whileInUse || permission == .always;

  Future<void> _moveTo(Position position) async {
    if (!mounted) return;
    final place = LatLng(position.latitude, position.longitude);
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(place, 14));
  }

  Future<void> _goToDriver() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == .denied) {
        permission = await Geolocator.requestPermission();
      }
      // They said no just now. The map works without it.
      if (permission == .denied) return;
      if (!_isAllowed(permission)) {
        return _say("Allow location for Switch in your phone's settings.");
      }
      if (mounted) setState(() => _showsDriver = true);
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _say('Turn on location on your phone.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      await _moveTo(position);
    } on Exception {
      _say("Couldn't find where you are. Try again.");
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: const CameraPosition(
            target: _phnomPenh,
            zoom: 12,
          ),
          onMapCreated: _onMapCreated,
          // Tapping next to a pin closes the card.
          onTap: (_) => setState(() => _selected = null),
          markers: {
            for (final station in widget.stations)
              Marker(
                markerId: MarkerId(station.id),
                position: LatLng(station.latitude, station.longitude),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
                consumeTapEvents: true,
                onTap: () => setState(() => _selected = station),
              ),
          },
          myLocationEnabled: _showsDriver,
          // Replaced by our own buttons.
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: .end,
            spacing: 16,
            children: [
              FloatingActionButton.small(
                tooltip: 'Go to my location',
                onPressed: _goToDriver,
                child: const Icon(Icons.my_location),
              ),
              if (_selected case final station?) StationCard(station: station),
            ],
          ),
        ),
      ],
    );
  }
}
