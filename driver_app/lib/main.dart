import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets/pay_sheet.dart';
import 'widgets/try_again.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SwitchApp(session: Session(api: Api())..restore()));
}

final _billId = RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');

/// The bill in a link like https://switch.komnottra.org/pay/3f0c... Null for any other
/// link. Anyone can make a link, so nothing else in it is used.
String? billInLink(Uri link) => switch (link.pathSegments) {
  ['pay', final id] when _billId.hasMatch(id) => id,
  _ => null,
};

class SwitchApp extends StatefulWidget {
  const SwitchApp({super.key, required this.session});

  final Session session;

  @override
  State<SwitchApp> createState() => _SwitchAppState();
}

class _SwitchAppState extends State<SwitchApp> with WidgetsBindingObserver {
  /// From the link that opened the app. It waits here until the driver is logged in.
  final _billToPay = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The link, if the app was closed when the driver tapped it.
    final link = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    _billToPay.value = billInLink(Uri.tryParse(link) ?? Uri());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _billToPay.dispose();
    super.dispose();
  }

  /// The driver tapped a link while the app was already open.
  @override
  Future<bool> didPushRouteInformation(RouteInformation route) async {
    if (billInLink(route.uri) case final bill?) _billToPay.value = bill;
    // True: Flutter doesn't have to look for a page with this address.
    return true;
  }

  Widget _home(BuildContext context) {
    final session = widget.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => switch (session.status) {
        .loading => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        .loggedOut => LoginScreen(session: session),
        .loggedIn => _LoggedIn(session: session, billToPay: _billToPay),
        // The app opened without internet. The driver stays logged in.
        .unreachable => Scaffold(body: TryAgain(onPressed: session.restore)),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Switch',
      debugShowCheckedModeBanner: false,
      theme: switchTheme,
      // Like `home`, but `home` would look for a page with the address of the link
      // that opened the app.
      onGenerateInitialRoutes: (_) => [_firstPage()],
      onGenerateRoute: (_) => _firstPage(),
    );
  }

  Route<void> _firstPage() => MaterialPageRoute(
    settings: const RouteSettings(name: '/'),
    builder: _home,
  );
}

/// The onboarding for drivers who still need it, and then the five tabs. Opens the
/// pop-up to pay on top of them.
class _LoggedIn extends StatefulWidget {
  const _LoggedIn({required this.session, required this.billToPay});

  final Session session;
  final ValueNotifier<String?> billToPay;

  @override
  State<_LoggedIn> createState() => _LoggedInState();
}

class _LoggedInState extends State<_LoggedIn> {
  bool _needsOnboarding = false;
  bool _finishedOnboarding = false;

  @override
  void initState() {
    super.initState();
    // Decided only once. Saving their answers would otherwise close the onboarding
    // before the driver sees their savings.
    final driver = widget.session.driver;
    _needsOnboarding = driver != null && !driver.hasEv && !driver.hasAnswered;

    widget.billToPay.addListener(_openBill);
    // A pop-up can only open after the first page is there.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openBill());
  }

  @override
  void dispose() {
    widget.billToPay.removeListener(_openBill);
    super.dispose();
  }

  void _openBill() {
    final bill = widget.billToPay.value;
    if (bill == null || !mounted) return;
    // Only once.
    widget.billToPay.value = null;
    openPaySheet(context, widget.session, bill);
  }

  @override
  Widget build(BuildContext context) {
    if (_needsOnboarding && !_finishedOnboarding) {
      return OnboardingScreen(
        session: widget.session,
        onDone: () => setState(() => _finishedOnboarding = true),
      );
    }
    return HomeScreen(
      session: widget.session,
      startOnLoan: _finishedOnboarding,
    );
  }
}
