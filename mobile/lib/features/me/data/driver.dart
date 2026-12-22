enum Vehicle { moto, tuktuk, car }

enum EvStatus { none, applied, hasEv }

class Driver {
  const Driver({
    required this.name,
    required this.phone,
    required this.vehicle,
    required this.evStatus,
  });

  final String name, phone;
  final Vehicle vehicle;
  final EvStatus evStatus;
}

// Sample data. Replace with `api.get('/me')` once the API has that route.
const sampleDriver = Driver(
  name: 'Dara Sok',
  phone: '+855 12 000 000',
  vehicle: Vehicle.car,
  evStatus: EvStatus.applied,
);
