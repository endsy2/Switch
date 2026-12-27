import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import 'station_details.dart';
import 'station_pin.dart';

/// A Google map that fills the tab, with a pin for each station.
class StationMap extends StatefulWidget {
  const StationMap({super.key, required this.stations});

  final List<ChargingStation> stations;

  @override
  State<StationMap> createState() => _StationMapState();
}

class _StationMapState extends State<StationMap> {
  static const _phnomPenh = LatLng(11.5564, 104.9282);

  /// How much a tapped pin zooms in: 30%. In Google Maps, +1 is twice as close.
  static final _extraZoom = log(1.3) / ln2;

  GoogleMapController? _map;

  /// The pin the driver tapped.
  ChargingStation? _selected;

  /// How the map was zoomed before that, to go back to it.
  double? _zoomBefore;

  final _cardKey = GlobalKey();

  /// The driver's location stays on their phone. It is never sent to Switch.
  bool _showsDriver = false;

  /// The pictures for the pins, by power and by whether it is the chosen one.
  Map<(int, bool), BitmapDescriptor> _pins = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drawPins(MediaQuery.devicePixelRatioOf(context));
  }

  Future<void> _drawPins(double pixelRatio) async {
    final pins = {
      for (final power in {
        for (final station in widget.stations) station.powerKw,
      })
        for (final isSelected in [false, true])
          (power, isSelected): BitmapDescriptor.bytes(
            await drawStationPin(
              power,
              isSelected: isSelected,
              pixelRatio: pixelRatio,
            ),
            imagePixelRatio: pixelRatio,
          ),
    };
    if (mounted) setState(() => _pins = pins);
  }

  Future<void> _onMapCreated(GoogleMapController map) async {
    _map = map;
    // Only if they allowed it before. The question comes from the button.
    final permission = await Geolocator.checkPermission();
    if (!_isAllowed(permission) || !mounted) return;
    setState(() => _showsDriver = true);
    final position = await Geolocator.getLastKnownPosition();
    if (position != null) await _moveTo(position);
  }

  /// Opens a station's card, and moves its pin to the middle, a bit closer.
  Future<void> _open(ChargingStation station) async {
    setState(() => _selected = station);
    // The card has no height before it is on the screen.
    await WidgetsBinding.instance.endOfFrame;
    final zoomNow = await _map?.getZoomLevel();
    if (zoomNow == null || !mounted || _selected != station) return;
    final zoomBefore = _zoomBefore ??= zoomNow;
    // Drivers who zoomed in more themselves stay there.
    final zoom = max(zoomNow, zoomBefore + _extraZoom);
    await _map?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: _centerFor(station, zoom), zoom: zoom),
      ),
    );
  }

  /// Where the middle of the map has to be, to see the pin in the middle of the part
  /// above the card. That is a bit south of the pin: half the card's height.
  LatLng _centerFor(ChargingStation station, double zoom) {
    final cardHeight = _cardKey.currentContext?.size?.height ?? 0;
    // At zoom 0 the whole world is 256 pixels wide. Every +1 doubles that.
    final degreesPerPixel =
        360 / (256 * pow(2, zoom)) * cos(station.latitude * pi / 180);
    return LatLng(
      station.latitude - cardHeight / 2 * degreesPerPixel,
      station.longitude,
    );
  }

  /// Closes the card and zooms back out. The map stays at the same place.
  Future<void> _close() async {
    final zoomBefore = _zoomBefore;
    setState(() => _selected = null);
    _zoomBefore = null;
    if (zoomBefore == null) return;
    final zoomNow = await _map?.getZoomLevel();
    if (zoomNow == null || !mounted || _selected != null) return;
    // Drivers who zoomed in or out themselves keep that.
    final isOurs =
        zoomNow > zoomBefore && zoomNow < zoomBefore + _extraZoom + 0.01;
    if (isOurs) await _map?.animateCamera(CameraUpdate.zoomTo(zoomBefore));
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
          onTap: (_) => _close(),
          markers: {
            for (final station in widget.stations)
              Marker(
                markerId: MarkerId(station.id),
                position: LatLng(station.latitude, station.longitude),
                icon:
                    _pins[(station.powerKw, station == _selected)] ??
                    // Only until our own pins are drawn.
                    BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueGreen,
                    ),
                // The chosen one is never behind another pin.
                zIndexInt: station == _selected ? 1 : 0,
                // We move the map ourselves. Google would ignore the card.
                consumeTapEvents: true,
                onTap: () => _open(station),
              ),
          },
          myLocationEnabled: _showsDriver,
          // Replaced by our own buttons.
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
        ),
        if (widget.stations.isEmpty)
          const Align(
            alignment: .topCenter,
            child: Card(
              color: Colors.white,
              margin: .all(16),
              child: Padding(
                padding: .all(16),
                child: Text('No stations yet. Check back soon.'),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            crossAxisAlignment: .end,
            children: [
              Padding(
                padding: const .all(16),
                child: FloatingActionButton.small(
                  tooltip: 'Go to my location',
                  backgroundColor: Colors.white,
                  foregroundColor: inkColor,
                  shape: const CircleBorder(),
                  onPressed: _goToDriver,
                  child: const Icon(Icons.my_location),
                ),
              ),
              if (_selected case final station?)
                Material(
                  key: _cardKey,
                  color: Colors.white,
                  elevation: 8,
                  borderRadius: const .vertical(top: .circular(26)),
                  child: Padding(
                    padding: const .all(20),
                    child: StationDetails(station: station),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
