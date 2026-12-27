import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/car_row.dart';
import '../widgets/meeting_buttons.dart';
import '../widgets/step_list.dart';
import '../widgets/try_again.dart';

/// Every loan the driver asked for, with the banks' answers.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key, required this.session});

  final Session session;

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  bool _failed = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Also loads again when the driver comes back from another app.
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await widget.session.loadApplications();
    if (!mounted) return;
    if (widget.session.status != .loggedIn) {
      // The login no longer works. Close this page to show the login screen.
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _failed = !loaded);
    // Only now: the answers are really on the screen.
    if (loaded) await widget.session.markAnswersSeen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My applications')),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          // An old list could hide a new answer, so it isn't shown instead.
          if (_failed) return TryAgain(onPressed: _load);
          final applications = widget.session.applications;
          if (applications == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const .all(16),
              // Pulling down also works when the list is short.
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (applications.isEmpty)
                  const Padding(
                    padding: .all(24),
                    child: Text(
                      'No applications yet. Choose a car in Loan to apply.',
                      textAlign: .center,
                    ),
                  ),
                for (final application in applications)
                  Padding(
                    padding: const .only(bottom: 16),
                    child: _ApplicationCard(application),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard(this.application);

  final LoanApplication application;

  /// What happened so far, and what comes next if it isn't over.
  List<LoanStep> get _steps {
    final LoanApplication(:meeting, :answeredAt, :closedAt) = application;
    final answeredOn = answeredAt == null ? null : dayAndMonth(answeredAt);
    final closedOn = closedAt == null ? null : dayAndMonth(closedAt);
    final reason = 'Reason: ${application.refusalReason}';
    final saidYes = LoanStep(.done, 'The bank said yes', answeredOn);
    return [
      LoanStep(.done, 'You applied', dayAndMonth(application.appliedAt)),
      ...switch (application.status) {
        .waiting => const [
          LoanStep(
            .now,
            'The bank is looking at it',
            "We'll tell you here when they answer",
          ),
          LoanStep(.later, 'Meet the bank'),
          LoanStep(.later, 'Your loan starts'),
        ],
        .approved => [
          saidYes,
          LoanStep(
            .now,
            'Meet the bank',
            meeting == null
                ? 'The bank will contact you'
                : '${meetingTime(meeting.at)}\n'
                      '${meeting.branch}, ${meeting.address}',
          ),
          const LoanStep(.later, 'Your loan starts', 'Then your Tasks open'),
        ],
        .refused => [
          LoanStep(
            .failed,
            'The bank said no',
            [?answeredOn, reason].join(' · '),
          ),
        ],
        .started => [
          saidYes,
          LoanStep(
            .done,
            'Your loan started',
            [?closedOn, 'Your Tasks are open now'].join(' · '),
          ),
        ],
        .cancelled => [
          saidYes,
          LoanStep(
            .failed,
            "The loan didn't go ahead",
            [?closedOn, reason].join(' · '),
          ),
        ],
      },
    ];
  }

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
            CarRow(
              photo: application.carPhoto,
              name: application.carName,
              children: [
                Text(application.bank),
                Text(
                  '${perMonth(application.paymentPerMonth)} for '
                  '${application.months} months',
                ),
              ],
            ),
            StepList(_steps),
            // Afterwards, the meeting is over.
            if (application.meeting case final meeting?
                when application.status == .approved)
              MeetingButtons(bank: application.bank, meeting: meeting),
          ],
        ),
      ),
    );
  }
}
