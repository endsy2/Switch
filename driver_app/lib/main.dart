import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'session.dart';
import 'widgets/try_again.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SwitchApp(session: Session(api: Api())..restore()));
}

class SwitchApp extends StatelessWidget {
  const SwitchApp({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Switch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.green)),
      home: ListenableBuilder(
        listenable: session,
        builder: (context, _) => switch (session.status) {
          .loading => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          .loggedOut => LoginScreen(session: session),
          .loggedIn => _LoggedIn(session: session),
          // The app opened without internet. The driver stays logged in.
          .unreachable => Scaffold(body: TryAgain(onPressed: session.restore)),
        },
      ),
    );
  }
}

/// The onboarding for drivers who still need it, and then the four tabs.
class _LoggedIn extends StatefulWidget {
  const _LoggedIn({required this.session});

  final Session session;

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
