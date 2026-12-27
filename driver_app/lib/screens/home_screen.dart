import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../widgets/driving_form.dart';
import 'applications_screen.dart';
import 'brands_screen.dart';
import 'charging_screen.dart';
import 'documents_screen.dart';
import 'invite_screen.dart';
import 'rewards_screen.dart';
import 'tasks_screen.dart';

/// The four tabs a driver sees after logging in.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    this.startOnLoan = false,
  });

  final Session session;

  /// After the onboarding, the driver goes to the cars instead of Tasks.
  final bool startOnLoan;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _titles = ['Tasks', 'Charging', 'Loan', 'Me'];
  late int _tab = widget.startOnLoan ? _titles.indexOf('Loan') : 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Checks for answers when the app opens, and when they come back to it.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        widget.session.loadApplications();
        widget.session.loadDriver();
      },
    );
    widget.session.loadApplications();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _openTab(int tab) {
    setState(() => _tab = tab);
    widget.session.loadApplications();
    if (_titles[tab] == 'Tasks') widget.session.loadDriver();
    if (_titles[tab] == 'Me') widget.session.loadDocuments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_tab])),
      body: switch (_tab) {
        1 => ChargingScreen(session: widget.session),
        2 => BrandsScreen(session: widget.session),
        3 => _MeTab(session: widget.session),
        _ => TasksScreen(
          session: widget.session,
          onApply: () => _openTab(_titles.indexOf('Loan')),
        ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _openTab,
        destinations: [
          for (final (index, icon) in const [
            Icons.checklist,
            Icons.ev_station,
            Icons.directions_car,
          ].indexed)
            NavigationDestination(icon: Icon(icon), label: _titles[index]),
          NavigationDestination(
            icon: Badge.count(
              count: widget.session.newAnswers,
              isLabelVisible: widget.session.newAnswers > 0,
              child: const Icon(Icons.person),
            ),
            label: _titles.last,
          ),
        ],
      ),
    );
  }
}

/// Opens the list of applications. Says what is new or still waiting.
class _ApplicationsRow extends StatelessWidget {
  const _ApplicationsRow({required this.session});

  final Session session;

  String? get _summary {
    final applications = session.applications;
    // Not loaded yet, or no internet.
    if (applications == null) return null;
    final waiting = applications
        .where((application) => application.status == .waiting)
        .length;
    return switch (session.newAnswers) {
      1 => '1 new answer',
      > 1 && final answers => '$answers new answers',
      _ when waiting > 0 => '$waiting waiting',
      _ when applications.isEmpty => 'No applications yet',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.description)),
      title: const Text('My applications'),
      subtitle: switch (_summary) {
        final summary? => Text(summary),
        null => null,
      },
      trailing: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          if (session.newAnswers > 0) Badge.count(count: session.newAnswers),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ApplicationsScreen(session: session),
        ),
      ),
    );
  }
}

/// Opens the driver's documents. Says how many they added.
class _DocumentsRow extends StatelessWidget {
  const _DocumentsRow({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final total = DocumentKind.values.length;
    final added = total - session.missingDocuments.length;
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.badge)),
      title: const Text('My documents'),
      // Not loaded yet, or no internet.
      subtitle: session.documents == null
          ? null
          : Text('$added of $total added'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DocumentsScreen(session: session),
        ),
      ),
    );
  }
}

class _MeTab extends StatelessWidget {
  const _MeTab({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final driver = session.driver;
    return ListView(
      padding: const .all(16),
      children: [
        if (driver != null)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(driver.fullName),
          ),
        _ApplicationsRow(session: session),
        _DocumentsRow(session: session),
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.card_giftcard)),
          title: const Text('My rewards'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RewardsScreen(session: session),
            ),
          ),
        ),
        // The backend refuses drivers without an EV too.
        if (driver?.hasEv ?? false)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.group_add)),
            title: const Text('Invite a friend'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => InviteScreen(session: session),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('My driving', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        DrivingForm(
          driver: driver,
          buttonLabel: 'Save',
          onSubmit: session.saveDriving,
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: session.logout,
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
      ],
    );
  }
}
