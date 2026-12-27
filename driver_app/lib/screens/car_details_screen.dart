import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/car_photo.dart';
import '../widgets/green_label.dart';
import '../widgets/loan_offers.dart';

/// One car's details, and what it really costs with a loan.
class CarDetailsScreen extends StatelessWidget {
  const CarDetailsScreen({super.key, required this.session, required this.car});

  final Session session;
  final Car car;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // Keeps the phone's clock and battery off the photo.
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // The back button stays when the photo is scrolled away.
            SliverAppBar(
              pinned: true,
              expandedHeight: MediaQuery.sizeOf(context).width * 9 / 16,
              leading: Center(
                child: BackButton(
                  style: IconButton.styleFrom(backgroundColor: Colors.white),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: CarPhoto(photo: car.photo, name: car.name),
              ),
            ),
            // Not a SliverList: that can forget the loan choices when scrolled away.
            SliverToBoxAdapter(
              child: Padding(
                padding: const .fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Row(
                      crossAxisAlignment: .start,
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Text(
                            car.name,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        Text(
                          formatDollars(car.price),
                          style: theme.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                    Text(
                      '${car.year} · up to ${car.rangeKm} km on a full battery',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (car.savings case final savings?) ...[
                      _FuelOrCharging(savings: savings),
                      const SizedBox(height: 28),
                    ],
                    CompareLoans(session: session, car: car),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fuel now compared with charging this car.
class _FuelOrCharging extends StatelessWidget {
  const _FuelOrCharging({required this.savings});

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
    final title = theme.textTheme.titleLarge?.copyWith(fontSize: 19);
    final Savings(:fuelPerMonth, :chargingPerMonth) = savings;
    final saved = savings.savedPerMonth;
    // The longest bar. Never 0, because the bars are divided by it.
    final most = max(1, max(fuelPerMonth, chargingPerMonth));
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        if (saved > 0)
          Wrap(
            spacing: 6,
            crossAxisAlignment: .center,
            children: [
              Text('You save about', style: title),
              GreenLabel(perMonth(saved), style: title),
            ],
          )
        else if (saved < 0)
          // Drivers should know this before they borrow money.
          Text(
            'This car costs you about ${perMonth(-saved)} more',
            style: title,
          )
        else
          Text('Charging costs about the same as your fuel', style: title),
        Table(
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: FlexColumnWidth(),
            2: IntrinsicColumnWidth(),
          },
          defaultVerticalAlignment: .middle,
          children: [
            _bar('Fuel now', fuelPerMonth, most, inkColor),
            _bar('Charging', chargingPerMonth, most, brandColor),
          ],
        ),
        Text(
          'A full charge costs about ${formatDollars('${savings.fullChargeCost}')} '
          'and lasts $_days. '
          'This is an estimate, using the price of fast charging.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  /// A name, a bar as long as the amount, and the amount.
  TableRow _bar(String label, int dollars, int most, Color color) => TableRow(
    children: [
      Text(label),
      Padding(
        padding: const .symmetric(horizontal: 12, vertical: 6),
        child: FractionallySizedBox(
          alignment: .centerLeft,
          widthFactor: dollars / most,
          child: Container(
            height: 16,
            decoration: BoxDecoration(color: color, borderRadius: .circular(5)),
          ),
        ),
      ),
      Text(
        formatDollars('$dollars'),
        textAlign: .end,
        style: const TextStyle(fontWeight: .w600),
      ),
    ],
  );
}
