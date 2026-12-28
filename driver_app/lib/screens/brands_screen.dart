import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/driving_form.dart';
import '../widgets/photo_card.dart';
import '../widgets/try_again.dart';
import 'cars_screen.dart';

/// Puts cars of the same brand together, with the brands from A to Z.
/// Inside a brand, the cars keep the backend's order: cheapest first.
List<List<Car>> groupByBrand(List<Car> cars) {
  final brands = <String, List<Car>>{};
  for (final car in cars) {
    // "BYD" and "byd" are the same brand.
    brands.putIfAbsent(car.brand.toLowerCase(), () => []).add(car);
  }
  final names = brands.keys.toList()..sort();
  return [for (final name in names) brands[name]!];
}

/// The cars: the driver picks a brand first, then one of its cars. Shown on the Loan
/// tab, or on its own page if their loan has started.
class BrandsScreen extends StatefulWidget {
  const BrandsScreen({super.key, required this.session, this.above});

  final Session session;

  /// Shown above the cars, and moves with them when the driver scrolls.
  final Widget? above;

  @override
  State<BrandsScreen> createState() => _BrandsScreenState();
}

class _BrandsScreenState extends State<BrandsScreen> {
  late Future<List<Car>> _cars = _load();

  Future<List<Car>> _load() async {
    try {
      return await widget.session.call(widget.session.api.cars);
    } on ApiException {
      if (mounted) closeIfLoggedOut(context, widget.session);
      rethrow;
    }
  }

  Future<void> _reload() async {
    final cars = _load();
    // Needs { }: setState doesn't accept a function that returns a Future.
    setState(() {
      _cars = cars;
    });
    // Keeps the pull-to-refresh circle until the answers are here.
    await Future.wait([
      cars.then((_) {}, onError: (_) {}),
      widget.session.loadApplications(),
    ]);
  }

  Future<String?> _saveDriving(String fuelPerDay, int kmPerDay) async {
    final error = await widget.session.saveDriving(fuelPerDay, kmPerDay);
    if (!mounted || closeIfLoggedOut(context, widget.session)) return error;
    // Get the cars again, now with this driver's savings.
    if (error == null) _reload();
    return error;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _cars,
      builder: (context, snapshot) {
        // While refreshing, the brands already on screen stay visible.
        if (snapshot.connectionState != .done && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return TryAgain(onPressed: _reload);
        final brands = groupByBrand(snapshot.requireData);
        const noCars = Center(child: Text('No cars yet. Check back soon.'));
        if (brands.isEmpty && widget.above == null) return noCars;
        final driver = widget.session.driver;
        final boxes = [
          ?widget.above,
          if (brands.isEmpty)
            noCars
          else if (driver != null && !driver.hasAnswered)
            _SavingsQuestions(driver: driver, onSubmit: _saveDriving),
          for (final cars in brands)
            _BrandCard(session: widget.session, cars: cars),
        ];
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const .all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: boxes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) => boxes[index],
          ),
        );
      },
    );
  }
}

/// Shown above the brands until the driver answers. They can also just scroll past.
class _SavingsQuestions extends StatelessWidget {
  const _SavingsQuestions({required this.driver, required this.onSubmit});

  final Driver driver;
  final Future<String?> Function(String fuelPerDay, int kmPerDay) onSubmit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            Text(
              'How much could you save?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            DrivingForm(
              driver: driver,
              buttonLabel: 'Show my savings',
              onSubmit: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.session, required this.cars});

  final Session session;

  /// Every car of this brand.
  final List<Car> cars;

  @override
  Widget build(BuildContext context) {
    final cheapest = cars.first;
    final count = cars.length == 1 ? '1 car' : '${cars.length} cars';
    // The car of this brand that saves the most.
    final best = cars
        .map((car) => car.savings?.savedPerMonth ?? 0)
        .reduce((a, b) => a > b ? a : b);
    return PhotoCard(
      car: cars.firstWhere((car) => car.photo != null, orElse: () => cheapest),
      title: cheapest.brand,
      subtitle: '$count · from ${formatDollars(cheapest.price)}',
      savingsLabel: 'Save up to about',
      savedPerMonth: best,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CarsScreen(session: session, cars: cars),
        ),
      ),
    );
  }
}
