import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'screens/placeholder.dart';

void main() => runApp(const SwitchApp());

class SwitchApp extends StatelessWidget {
  const SwitchApp({super.key, this.locale = const Locale('km')});
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c)!.appTitle,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates, // material_ui: includes widgets + cupertino
      ],
      theme: ThemeData(colorSchemeSeed: const Color(0xFF00B14F)),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final labels = [t.tabTasks, t.tabCharge, t.tabLoan, t.tabMe];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [for (final l in labels) PlaceholderScreen(l)],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.task_alt), label: t.tabTasks),
          NavigationDestination(icon: const Icon(Icons.ev_station), label: t.tabCharge),
          NavigationDestination(icon: const Icon(Icons.account_balance), label: t.tabLoan),
          NavigationDestination(icon: const Icon(Icons.person), label: t.tabMe),
        ],
      ),
    );
  }
}
