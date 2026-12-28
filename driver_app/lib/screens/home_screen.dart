import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'charging_screen.dart';
import 'loan_screen.dart';
import 'me_screen.dart';
import 'scan_screen.dart';
import 'tasks_screen.dart';

/// The five tabs a driver sees after logging in.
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
  static const _titles = ['Tasks', 'Charging', 'Scan', 'Loan', 'Me'];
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
      appBar: switch (_titles[_tab]) {
        // Loan has its own title, and Me shows the driver's name instead.
        'Loan' || 'Me' => null,
        final title => AppBar(title: Text(title)),
      },
      body: switch (_titles[_tab]) {
        'Charging' => ChargingScreen(session: widget.session),
        'Scan' => const ScanScreen(),
        'Loan' => LoanScreen(session: widget.session),
        'Me' => MeScreen(session: widget.session),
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
            Icons.qr_code_scanner,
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
