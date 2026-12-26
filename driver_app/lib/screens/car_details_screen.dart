import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/car_photo.dart';
import '../widgets/loan_offers.dart';
import '../widgets/money_row.dart';

/// One car's details, and what it really costs with a loan.
class CarDetailsScreen extends StatelessWidget {
  const CarDetailsScreen({super.key, required this.session, required this.car});

  final Session session;
  final Car car;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(car.name)),
      // Not a ListView: that can forget the loan choices when scrolled away.
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            CarPhoto(car: car),
            if (car.savings case final savings?) _SavingsBox(savings: savings),
            CompareLoans(session: session, car: car),
            ListTile(
              title: const Text('Price'),
              subtitle: Text(formatDollars(car.price)),
            ),
            ListTile(title: const Text('Year'), subtitle: Text('${car.year}')),
            ListTile(
              title: const Text('Range on a full battery'),
              subtitle: Text('Up to ${car.rangeKm} km'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fuel now compared with charging this car.
class _SavingsBox extends StatelessWidget {
  const _SavingsBox({required this.savings});

  final Savings savings;

  String get _days => switch (savings.fullChargeDays) {
    < 1 => 'less than 1 day',
    1 => 'about 1 day',
    // "2 days", not "2.0 days".
    final days => 'about ${'$days'.replaceFirst('.0', '')} days',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = savings.savedPerMonth;
    return Card(
      margin: const .all(16),
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Text(
              saved > 0 ? 'Your savings' : 'Fuel or charging',
              style: theme.textTheme.titleMedium,
            ),
            MoneyRow('Fuel now', perMonth(savings.fuelPerMonth)),
            MoneyRow('Charging', perMonth(savings.chargingPerMonth)),
            const Divider(),
            if (saved > 0)
              MoneyRow(
                'You save about',
                perMonth(saved),
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: .bold,
                ),
              )
            else if (saved < 0)
              // Drivers should know this before they borrow money.
              MoneyRow(
                'This car costs you more, about',
                perMonth(-saved),
                style: const TextStyle(fontWeight: .bold),
              )
            else
              const Text('Charging costs about the same as your fuel.'),
            Text(
              'A full charge costs about ${formatDollars('${savings.fullChargeCost}')} '
              'and lasts $_days.',
            ),
            Text(
              'This is an estimate, using the price of fast charging.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
