import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/money_row.dart';
import '../widgets/open_link.dart';
import '../widgets/try_again.dart';
import 'brands_screen.dart';

/// The Loan tab: the cars, or the driver's own loan once it has started.
class LoanScreen extends StatefulWidget {
  const LoanScreen({super.key, required this.session});

  final Session session;

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.session.applications == null) _load();
  }

  Future<void> _load() async {
    final loaded = await widget.session.loadApplications();
    if (mounted) setState(() => _failed = !loaded);
  }

  @override
  Widget build(BuildContext context) {
    final applications = widget.session.applications;
    if (applications == null) {
      // Without an EV there can't be a started loan, so there's no need to wait.
      if (!(widget.session.driver?.hasEv ?? false)) {
        return BrandsScreen(session: widget.session);
      }
      return _failed
          ? TryAgain(onPressed: _load)
          : const Center(child: CircularProgressIndicator());
    }
    final started = [
      for (final application in applications)
        if (application.status == .started) application,
    ];
    if (started.isEmpty) return BrandsScreen(session: widget.session);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const .all(16),
        // Pulling down also works when everything fits on the screen.
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          for (final loan in started)
            Padding(padding: const .only(bottom: 16), child: _LoanCard(loan)),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Other EVs')),
                  body: BrandsScreen(session: widget.session),
                ),
              ),
            ),
            child: const Text('See other EVs'),
          ),
        ],
      ),
    );
  }
}

/// What the driver agreed to when they applied. Only the bank knows what they have
/// paid since then.
class _LoanCard extends StatelessWidget {
  const _LoanCard(this.loan);

  final LoanApplication loan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text('My loan', style: theme.textTheme.titleMedium),
                ),
                Text(
                  'Loan started',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: .bold,
                  ),
                ),
              ],
            ),
            Text('${loan.carName}\n${loan.bank}'),
            Text(
              'About ${perMonth(loan.paymentPerMonth)}',
              style: theme.textTheme.headlineSmall,
            ),
            const Divider(),
            MoneyRow('Loan', formatDollars(loan.loanAmount)),
            MoneyRow('Deposit', formatDollars(loan.deposit)),
            if (loan.closedAt case final startedOn?)
              MoneyRow('Started', fullDate(startedOn)),
            MoneyRow('Length', '${loan.months} months'),
            Text('Interest: ${loan.interestInWords}'),
            const Divider(),
            Text(
              'This is an estimate. Your contract with the bank has the exact '
              'payments.',
              style: theme.textTheme.bodySmall,
            ),
            // The oldest loans don't have a branch.
            if (loan.meeting?.phone case final phone?) ...[
              const Text('Questions about payments?'),
              OutlinedButton.icon(
                onPressed: () => openLink(
                  context,
                  Uri(scheme: 'tel', path: phone),
                  "Couldn't open the phone. Call $phone.",
                ),
                icon: const Icon(Icons.phone),
                label: const Text('Call the bank'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
