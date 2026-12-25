import 'package:material_ui/material_ui.dart';

import '../session.dart';

/// The four tabs a driver sees after logging in.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.session});

  final Session session;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _titles = ['Tasks', 'Charging', 'Loan', 'Me'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_tab])),
      body: _tab == 3
          ? _MeTab(session: widget.session)
          : const Center(child: Text('Coming soon')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: [
          for (final (index, icon) in const [
            Icons.checklist,
            Icons.ev_station,
            Icons.directions_car,
            Icons.person,
          ].indexed)
            NavigationDestination(icon: Icon(icon), label: _titles[index]),
        ],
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
            subtitle: Text(driver.phone),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: session.logout,
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
      ],
    );
  }
}
