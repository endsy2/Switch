import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/photo_card.dart';
import 'car_details_screen.dart';

/// The cars of one brand.
class CarsScreen extends StatelessWidget {
  const CarsScreen({super.key, required this.session, required this.cars});

  final Session session;
  final List<Car> cars;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(cars.first.brand)),
      body: ListView.separated(
        padding: const .all(16),
        itemCount: cars.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final car = cars[index];
          final saved = car.savings?.savedPerMonth ?? 0;
          return PhotoCard(
            car: car,
            title: '${car.model} ${car.year}',
            subtitle: '${formatDollars(car.price)} · ${car.rangeKm} km',
            savings: saved > 0
                ? 'Save about ${formatDollars('$saved')}/month'
                : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CarDetailsScreen(session: session, car: car),
              ),
            ),
          );
        },
      ),
    );
  }
}
