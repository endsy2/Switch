import 'package:latlong2/latlong.dart';

enum StationFilter { all, fast, free }

class Station {
  const Station({
    required this.name,
    required this.areaKm,
    required this.areaEn,
    required this.point,
    required this.free,
    required this.total,
    required this.powerKw,
    required this.priceCents,
    this.dc = true,
    this.discountPct = 0,
    this.waitMinutes = 0,
  });

  final String name, areaKm, areaEn;
  final LatLng point;
  final int free, total, powerKw;

  /// Per kWh.
  final int priceCents;
  final bool dc;
  final int discountPct, waitMinutes;

  /// Price after the partner discount, rounded to the cent.
  int get driverPriceCents => (priceCents * (100 - discountPct) + 50) ~/ 100;

  double kmFrom(LatLng from) => const Distance().as(LengthUnit.Meter, from, point) / 1000;
}

/// Stations matching [query] (name or area) and [filter], nearest first.
List<Station> findStations(
  List<Station> all,
  LatLng from, {
  String query = '',
  StationFilter filter = StationFilter.all,
}) {
  final q = query.trim().toLowerCase();
  return all
      .where(
        (s) =>
            '${s.name} ${s.areaKm} ${s.areaEn}'.toLowerCase().contains(q) &&
            switch (filter) {
              StationFilter.all => true,
              StationFilter.fast => s.dc,
              StationFilter.free => s.free > 0,
            },
      )
      .toList()
    ..sort((a, b) => a.kmFrom(from).compareTo(b.kmFrom(from)));
}

// ponytail: fixed point in central Phnom Penh. Swap for GPS (geolocator + location permission) for real distances.
const driverPoint = LatLng(11.5625, 104.9130);

// ponytail: sample data. Replace with `api.get('/stations')` once the API has that route.
const sampleStations = [
  Station(
    name: 'Toul Kork Charge Hub',
    areaKm: 'ទួលគោក',
    areaEn: 'Toul Kork',
    point: LatLng(11.5710, 104.9065),
    free: 2,
    total: 4,
    powerKw: 60,
    priceCents: 25,
    discountPct: 20,
  ),
  Station(
    name: 'Riverside EV Stop',
    areaKm: 'ដូនពេញ',
    areaEn: 'Daun Penh',
    point: LatLng(11.5700, 104.9305),
    free: 1,
    total: 3,
    powerKw: 50,
    priceCents: 25,
  ),
  Station(
    name: 'BKK1 Green Point',
    areaKm: 'បឹងកេងកង១',
    areaEn: 'BKK1',
    point: LatLng(11.5510, 104.9250),
    free: 0,
    total: 4,
    powerKw: 60,
    priceCents: 25,
    waitMinutes: 15,
  ),
  Station(
    name: 'Sen Sok Charge Park',
    areaKm: 'សែនសុខ',
    areaEn: 'Sen Sok',
    point: LatLng(11.5850, 104.8870),
    free: 5,
    total: 6,
    powerKw: 60,
    priceCents: 25,
  ),
  Station(
    name: 'Chbar Ampov Plug',
    areaKm: 'ច្បារអំពៅ',
    areaEn: 'Chbar Ampov',
    point: LatLng(11.5400, 104.9380),
    free: 3,
    total: 4,
    powerKw: 22,
    priceCents: 25,
    dc: false,
  ),
];
