import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/big_number.dart';
import '../widgets/car_row.dart';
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
    // Without an EV there can't be a started loan, so there's no need to wait.
    if (applications == null && (widget.session.driver?.hasEv ?? false)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Loan')),
        body: _failed
            ? TryAgain(onPressed: _load)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final started = [
      for (final application in applications ?? const <LoanApplication>[])
        if (application.status == .started) application,
    ];
    if (started.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Find your EV')),
        body: BrandsScreen(session: widget.session),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('My loan'), backgroundColor: brandColor),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const .only(bottom: 16),
          // Pulling down also works when everything fits on the screen.
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            for (final loan in started) _MyLoan(loan),
            Center(
              child: TextButton(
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
            ),
          ],
        ),
      ),
    );
  }
}

/// What the driver agreed to when they applied. Only the bank knows what they have
/// paid since then.
class _MyLoan extends StatelessWidget {
  const _MyLoan(this.loan);

  final LoanApplication loan;

  @override
  Widget build(BuildContext context) {
    return BigNumber(
      above: 'About',
      dollars: loan.paymentPerMonth,
      below: 'a month, to ${loan.bank}',
      children: [
        CarRow(
          photo: loan.carPhoto,
          name: loan.carName,
          children: [
            if (loan.closedAt case final startedOn?)
              Text('Started ${fullDate(startedOn)}'),
          ],
        ),
        const SizedBox(height: 8),
        _Detail('Loan', formatDollars(loan.loanAmount)),
        _Detail('Deposit', formatDollars(loan.deposit)),
        _Detail('Length', '${loan.months} months'),
        _Detail('Interest', loan.interestInWords),
        const SizedBox(height: 12),
        Text(
          'This is an estimate. Your contract with the bank has the exact '
          'payments.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        // The oldest loans don't have a branch.
        if (loan.meeting?.phone case final phone?) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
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
    );
  }
}

/// A grey name on the left and its value on the right, with a thin line below.
class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const .symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 24,
        children: [
          Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
          Expanded(
            child: Text(
              value,
              textAlign: .end,
              style: const TextStyle(fontWeight: .w600),
            ),
          ),
        ],
      ),
    );
  }
}
