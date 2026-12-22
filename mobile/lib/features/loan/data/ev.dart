class Ev {
  const Ev({required this.name, required this.priceCents});
  final String name;
  final int priceCents;
}

// SAMPLE prices, not confirmed for these models. Replace with the API's list once it has that route.
// Changing a price also means changing every bank's quote for it in `bank.dart`.
const sampleEvs = [
  Ev(name: 'Volta City 5', priceCents: 2190000),
  Ev(name: 'Sora e-Sedan', priceCents: 2490000),
  Ev(name: 'Volta Ride 7', priceCents: 2555000),
];
