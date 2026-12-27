import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/car_photo.dart';
import '../widgets/green_label.dart';
import '../widgets/loan_offers.dart';
import '../widgets/money_bars.dart';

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

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 19);
    final saved = savings.savedPerMonth;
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
        MoneyBars([
          MoneyBar('Fuel now', [
            (dollars: savings.fuelPerMonth, color: inkColor),
          ]),
          MoneyBar('Charging', [
            (dollars: savings.chargingPerMonth, color: brandColor),
          ]),
        ]),
      ],
    );
  }
}
