import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/meeting_details.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (status, color, message) = switch (application.status) {
      .waiting => (
        'Waiting',
        theme.colorScheme.onSurfaceVariant,
        'The bank is looking at it.',
      ),
      .approved => (
        'Approved',
        theme.colorScheme.primary,
        'The bank will contact you.',
      ),
      .refused => (
        'Refused',
        theme.colorScheme.error,
        'Reason: ${application.refusalReason}',
      ),
      .started => (
        'Loan started',
        theme.colorScheme.primary,
        'Your Tasks are open now.',
      ),
      .cancelled => (
        "Didn't go ahead",
        theme.colorScheme.error,
        'Reason: ${application.refusalReason}',
      ),
    };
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
                  child: Text(
                    application.bank,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  status,
                  style: TextStyle(color: color, fontWeight: .bold),
                ),
              ],
            ),
            Text(application.carName),
            Text(
              '${perMonth(application.paymentPerMonth)} for '
              '${application.months} months',
            ),
            const Divider(),
            // Afterwards, the meeting is over.
            if (application.meeting case final meeting?
                when application.status == .approved)
              MeetingDetails(bank: application.bank, meeting: meeting)
            else
              Text(message),
          ],
        ),
      ),
    );
  }
}
