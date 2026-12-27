import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/driving_form.dart';
import '../widgets/invite_code_dialog.dart';
import '../widgets/money_row.dart';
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
          const SizedBox(height: 24),
          if (widget.session.driver?.invitedBy case final friend?)
            Text('Invited by $friend ✓', textAlign: .center)
          else
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => InviteCodeDialog(session: widget.session),
              ),
              child: const Text('I have an invite code'),
            ),
        ],
      ),
    );
  }
}

/// The lowest and highest savings of all the cars, so no car is advertised.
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
    final savings = [for (final car in cars) ?car.savings]
      ..sort((a, b) => a.savedPerMonth.compareTo(b.savedPerMonth));
    if (savings.isEmpty || savings.last.savedPerMonth <= 0) {
      return [
        Text('Here are the EVs you can get', style: theme.headlineMedium),
      ];
    }

    // The fuel is the same for every car, so the car that saves the least is also
    // the one that costs the most to charge.
    final least = savings.first;
    final most = savings.last;
    final saved = least.savedPerMonth > 0
        ? _range(least.savedPerMonth, most.savedPerMonth)
        : 'up to ${formatDollars('${most.savedPerMonth}')}';
    return [
      Text('You could save', style: theme.titleLarge),
      const SizedBox(height: 8),
      Text('$saved a month', style: theme.headlineMedium),
      const SizedBox(height: 24),
      MoneyRow('Fuel now', perMonth(most.fuelPerMonth)),
      const SizedBox(height: 8),
      MoneyRow(
        'Charging an EV',
        '${_range(most.chargingPerMonth, least.chargingPerMonth)}/month',
      ),
      const SizedBox(height: 24),
      const Text(
        'It depends on the car you choose. This is an estimate, and '
        "doesn't include the loan payment.",
      ),
    ];
  }
}

/// Turns 197 and 232 into "$197 to $232", and 232 twice into "$232".
String _range(int lowest, int highest) => lowest == highest
    ? formatDollars('$lowest')
    : '${formatDollars('$lowest')} to ${formatDollars('$highest')}';
