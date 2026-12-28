import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/driving_form.dart';
import '../widgets/money_bars.dart';
import '../widgets/try_again.dart';

/// Shown once, after the first login of a driver without an EV: asks how much they
/// drive, and then shows how much they could save.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.session,
    required this.onDone,
  });

  final Session session;

  /// The driver wants to see the cars.
  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  Future<String?> _saveDriving(String fuelPerDay, int kmPerDay) async {
    final error = await widget.session.saveDriving(fuelPerDay, kmPerDay);
    if (error == null && mounted) {
      // Not awaited: the answers are saved, so the form is finished.
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                _SavingsScreen(session: widget.session, onDone: widget.onDone),
          ),
        ),
      );
    }
    return error;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: widget.session.logout,
            child: const Text('Log out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const .all(24),
        children: [
          Text(
            'Want to switch to an EV?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          const Text(
            'Tell us how much you drive, and see how much you could save.',
          ),
          const SizedBox(height: 24),
          DrivingForm(
            driver: widget.session.driver,
            buttonLabel: 'See my savings',
            onSubmit: _saveDriving,
          ),
          const SizedBox(height: 16),
          const Text('You can change this later in Me.', textAlign: .center),
        ],
      ),
    );
  }
}

/// The average savings of all the cars, so no car is advertised.
class _SavingsScreen extends StatefulWidget {
  const _SavingsScreen({required this.session, required this.onDone});

  final Session session;
  final VoidCallback onDone;

  @override
  State<_SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<_SavingsScreen> {
  /// Null until they are loaded.
  List<Car>? _cars;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Car>? cars;
    try {
      cars = await widget.session.call(widget.session.api.cars);
    } on Exception {
      // Shows the button to try again.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() {
      _failed = cars == null;
      _cars = cars;
    });
  }

  void _seeCars() {
    // Changes the page below first, so this one closes on top of the cars.
    widget.onDone();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: switch (_cars) {
        _ when _failed => TryAgain(onPressed: _load),
        null => const Center(child: CircularProgressIndicator()),
        final cars => ListView(
          padding: const .all(24),
          children: [
            ..._summary(context, cars),
            const SizedBox(height: 32),
            FilledButton(onPressed: _seeCars, child: const Text('See EV cars')),
          ],
        ),
      },
    );
  }

  List<Widget> _summary(BuildContext context, List<Car> cars) {
    final theme = Theme.of(context).textTheme;
    // A car without a battery size has no savings.
    final savings = [for (final car in cars) ?car.savings];
    // The fuel is the same for every car.
    final fuel = savings.firstOrNull?.fuelPerMonth ?? 0;
    final charging = savings.isEmpty
        ? 0
        : (savings.fold(0, (sum, car) => sum + car.chargingPerMonth) /
                  savings.length)
              .round();
    // Not the average of the savings: after rounding, the 3 amounts on the screen
    // might not add up.
    final saved = fuel - charging;
    if (saved <= 0) {
      return [
        Text('Here are the EVs you can get', style: theme.headlineMedium),
      ];
    }

    return [
      Text('You could save about', style: theme.titleLarge),
      const SizedBox(height: 8),
      Text('${formatDollars('$saved')} a month', style: theme.headlineMedium),
      const SizedBox(height: 24),
      MoneyBars([
        MoneyBar('Fuel now', [(dollars: fuel, color: inkColor)]),
        MoneyBar('Charging an EV', [(dollars: charging, color: brandColor)]),
      ]),
      const SizedBox(height: 24),
      const Text(
        "This is the average of all our EVs. It's an estimate, and doesn't "
        'include the loan payment.',
      ),
    ];
  }
}
