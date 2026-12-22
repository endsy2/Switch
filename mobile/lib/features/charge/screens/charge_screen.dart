import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/station.dart';
import '../data/tile_client.dart';
import '../widgets/station_widgets.dart';

/// Quiets OSM's colours to a pale green-grey so the pins carry the screen.
const _quietMap = ColorFilter.matrix([
  0.191, 0.322, 0.037, 0, 108, //
  0.180, 0.352, 0.036, 0, 112, //
  0.185, 0.330, 0.050, 0, 108, //
  0, 0, 0, 1, 0,
]);

class ChargeScreen extends StatefulWidget {
  const ChargeScreen({super.key});

  @override
  State<ChargeScreen> createState() => _ChargeScreenState();
}

class _ChargeScreenState extends State<ChargeScreen> with SingleTickerProviderStateMixin {
  final _map = MapController();
  final _deck = PageController(viewportFraction: 0.88);
  final _search = TextEditingController();
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  final _tileReset = StreamController<void>.broadcast();
  final _tileClient = TileClient();
  late final _tiles = NetworkTileProvider(httpClient: _tileClient);
  Timer? _tileRetry;
  StationFilter _filter = StationFilter.all;
  int _index = 0;

  /// True while the deck scrolls to a tapped pin, so the cards it passes don't move the map.
  bool _deckMoving = false;

  List<Station> get _found =>
      findStations(sampleStations, driverPoint, query: _search.text, filter: _filter);

  @override
  void dispose() {
    _tileRetry?.cancel();
    _tileReset.close();
    _tileClient.close();
    _flight.dispose();
    _search.dispose();
    _deck.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Tiles that fail (signal drop) stay blank unless the layer is reset. One retry per 5 s.
  void _retryTiles() {
    if (_tileRetry?.isActive ?? false) return;
    _tileRetry = Timer(const Duration(seconds: 5), () => _tileReset.add(null));
  }

  double get _deckHeight => 158 * max(1, MediaQuery.textScalerOf(context).scale(16) / 16);

  /// Fits points in the map area left between the search bar and the deck.
  CameraFit _fit(List<LatLng> points) => CameraFit.coordinates(
    coordinates: points,
    maxZoom: 13.8, // keeps neighbouring stations in view
    padding: EdgeInsets.fromLTRB(60, MediaQuery.paddingOf(context).top + 190, 60, _deckHeight + 60),
  );

  void _fly(List<LatLng> points) {
    final from = _map.camera;
    // With the keyboard open there may be no room to fit; just centre then.
    final roomy = MediaQuery.viewInsetsOf(context).bottom == 0;
    final to = roomy ? _fit(points).fit(from) : from.withPosition(center: points.last);
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(to.center, to.zoom);
      return;
    }
    final curve = CurvedAnimation(parent: _flight, curve: Curves.easeOutQuart);
    final lat = Tween(begin: from.center.latitude, end: to.center.latitude);
    final lng = Tween(begin: from.center.longitude, end: to.center.longitude);
    final zoom = Tween(begin: from.zoom, end: to.zoom);
    void tick() =>
        _map.move(LatLng(lat.evaluate(curve), lng.evaluate(curve)), zoom.evaluate(curve));
    _flight
      ..stop()
      ..reset()
      ..addListener(tick);
    _flight.forward().whenCompleteOrCancel(() {
      _flight.removeListener(tick);
      curve.dispose();
    });
  }

  void _show(int i) {
    setState(() => _index = i);
    _fly([driverPoint, _found[i].point]);
  }

  Future<void> _tapPin(int i) async {
    FocusScope.of(context).unfocus();
    _show(i);
    _deckMoving = true;
    await _deck.animateToPage(
      i,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutQuart,
    );
    _deckMoving = false;
  }

  void _narrow({StationFilter? filter}) {
    setState(() {
      _filter = filter ?? _filter;
      _index = 0;
    });
    if (_deck.hasClients) _deck.jumpToPage(0);
    if (_found.isNotEmpty) _fly([driverPoint, _found.first.point]);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final found = _found;
    final selected = found.isEmpty ? null : found[_index];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCameraFit: _fit([driverPoint, for (final s in sampleStations) s.point]),
              minZoom: 6,
              maxZoom: 18,
              backgroundColor: const Color(0xFFE9EFEB),
              onPointerDown: (_, _) => _flight.stop(),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              // ponytail: OSM's public tiles suit dev and a small pilot; use a paid tile host at scale.
              ColorFiltered(
                colorFilter: _quietMap,
                child: TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.switchev.switch_driver',
                  tileProvider: _tiles,
                reset: _tileReset.stream,
                  errorTileCallback: (_, _, _) => _retryTiles(),
                  evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
                ),
              ),
              // Straight-line distance, not a road route.
              if (selected != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [driverPoint, selected.point],
                      strokeWidth: 3,
                      color: AppColors.forest,
                      pattern: StrokePattern.dashed(segments: const [8, 7]),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  const Marker(point: driverPoint, width: 30, height: 30, child: _DriverDot()),
                  for (final (i, s) in found.indexed)
                    if (i != _index) _marker(s, i),
                  if (selected != null) _marker(selected, _index), // last, so it is on top
                ],
              ),
            ],
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 0,
            child: _searchBar(t),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // OpenStreetMap's licence requires visible credit.
                      const Flexible(
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(fontSize: 11, color: AppColors.ink),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: t.myLocation,
                        onPressed: () => _fly([driverPoint, for (final s in found) s.point]),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.forest,
                          elevation: 3,
                          shadowColor: const Color(0x66063828),
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.my_location),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: _deckHeight, child: found.isEmpty ? _empty(t) : _cards(found)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Marker _marker(Station s, int i) {
    final size = StationPin.size(selected: i == _index);
    return Marker(
      point: s.point,
      width: size.width,
      height: size.height,
      alignment: Alignment.topCenter, // the tail's tip sits on the station
      child: StationPin(station: s, selected: i == _index, onTap: () => _tapPin(i)),
    );
  }

  Widget _cards(List<Station> found) => PageView.builder(
    controller: _deck,
    clipBehavior: Clip.none,
    itemCount: found.length,
    onPageChanged: (i) {
      if (!_deckMoving) _show(i);
    },
    itemBuilder: (_, i) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: StationCard(
        station: found[i],
        km: found[i].kmFrom(driverPoint),
        selected: i == _index,
        onTap: () => _tapPin(i),
      ),
    ),
  );

  Widget _empty(AppLocalizations t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            t.stationsEmpty,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
          TextButton(
            onPressed: () {
              _search.clear();
              _narrow(filter: StationFilter.all);
            },
            child: Text(t.showAll, style: buttonText),
          ),
        ],
      ),
    ),
  );

  Widget _searchBar(AppLocalizations t) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Material(
          elevation: 4,
          shadowColor: const Color(0x66063828),
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: TextField(
            controller: _search,
            onChanged: (_) => _narrow(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: t.stationSearch,
              hintStyle: const TextStyle(color: AppColors.muted),
              prefixIcon: const Icon(Icons.search, color: AppColors.forest),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final f in StationFilter.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(switch (f) {
                    StationFilter.all => t.filterAll,
                    StationFilter.fast => t.filterFast,
                    StationFilter.free => t.filterFree,
                  }),
                  selected: f == _filter,
                  onSelected: (_) => _narrow(filter: f),
                  showCheckmark: false,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.forest,
                  labelStyle: TextStyle(
                    fontFamily: appFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: f == _filter ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _DriverDot extends StatelessWidget {
  const _DriverDot();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.forest,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 4),
      boxShadow: const [BoxShadow(color: Color(0x55063828), blurRadius: 6, offset: Offset(0, 2))],
    ),
    child: const Icon(Icons.navigation, size: 14, color: Colors.white),
  );
}
