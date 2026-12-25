import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'session.dart';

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
          .loggedIn => HomeScreen(session: session),
          .unreachable => _UnreachableScreen(session: session),
        },
      ),
    );
  }
}

/// Shown when the app opens without internet. The driver stays logged in.
class _UnreachableScreen extends StatelessWidget {
  const _UnreachableScreen({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const .all(24),
          child: Column(
            mainAxisSize: .min,
            spacing: 16,
            children: [
              const Text(unreachableMessage, textAlign: .center),
              FilledButton(
                onPressed: session.restore,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
