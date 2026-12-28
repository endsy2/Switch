import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/big_number.dart';
import '../widgets/car_row.dart';
import '../widgets/open_link.dart';
import '../widgets/step_list.dart';
import '../widgets/try_again.dart';
import 'applications_screen.dart';
import 'brands_screen.dart';

/// The Loan tab: the cars, with the driver's applications above them. Once a loan has
/// started, it shows that loan instead.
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
      final inProgress = [
        for (final application in applications ?? const <LoanApplication>[])
          if (application.status == .waiting || application.status == .approved)
            application,
      ];
      return Scaffold(
        appBar: AppBar(
          title: Text(inProgress.isEmpty ? 'Find your EV' : 'Loan'),
        ),
        body: BrandsScreen(
          session: widget.session,
          above: inProgress.isEmpty
              ? null
              : _InProgress(session: widget.session, applications: inProgress),
        ),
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

/// The applications that aren't over yet, and the heading of the cars below them.
class _InProgress extends StatelessWidget {
  const _InProgress({required this.session, required this.applications});

  final Session session;
  final List<LoanApplication> applications;

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 20);
    return Column(
      crossAxisAlignment: .start,
      spacing: 12,
      children: [
        Text(
          applications.length == 1 ? 'My application' : 'My applications',
          style: heading,
        ),
        for (final application in applications)
          _ProgressCard(
            application,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ApplicationsScreen(session: session),
              ),
            ),
          ),
        const SizedBox.shrink(),
        Text('Find your EV', style: heading),
      ],
    );
  }
}

/// The car, the bank, and how far the application is.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard(this.application, {required this.onTap});

  final LoanApplication application;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final saidYes = application.status == .approved;
    return Card(
      margin: .zero,
      // Keeps the grey of a tap inside the round corners.
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const .all(16),
          child: Column(
            spacing: 16,
            children: [
              CarRow(
                photo: application.carPhoto,
                name: application.carName,
                children: [Text(application.bank)],
              ),
              StepLine([
                const LoanStep(.done, 'Applied'),
                LoanStep(saidYes ? .done : .now, 'Answer'),
                LoanStep(saidYes ? .now : .later, 'Meeting'),
                const LoanStep(.later, 'Loan starts'),
              ]),
            ],
          ),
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
