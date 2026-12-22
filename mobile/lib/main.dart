import 'package:material_ui/material_ui.dart';

import 'core/app_locale.dart';
import 'core/navigation/app_navigator.dart';
import 'core/theme.dart';
import 'features/charge/screens/charge_screen.dart';
import 'features/loan/screens/loan_screen.dart';
import 'features/me/screens/me_screen.dart';
import 'features/tasks/screens/tasks_screen.dart';
import 'l10n/app_localizations.dart';
import 'shared/widgets/app_bottom_nav.dart';

void main() => runApp(const SwitchApp());

class SwitchApp extends StatelessWidget {
  const SwitchApp({super.key, this.locale = const Locale('km')});
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: appLocale,
      builder: (context, chosen, _) => MaterialApp(
        onGenerateTitle: (c) => AppLocalizations.of(c)!.appTitle,
        locale: chosen ?? locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates, // material_ui: includes widgets + cupertino
        ],
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        navigatorKey: AppNavigator.key,
        routes: {
          AppRoutes.home: (_) => const HomeShell(),
        },
      ),
    );
  }
}

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: AppNavigator.tab,
        builder: (context, tab, _) => Scaffold(
          // No SafeArea: Tasks and Charge draw behind the status bar. Each screen pads itself.
          body: IndexedStack(
            index: tab.index,
            // Same order as AppTab.
            children: const [TasksScreen(), ChargeScreen(), LoanScreen(), MeScreen()],
          ),
          bottomNavigationBar: AppBottomNav(current: tab),
        ),
      );
}
