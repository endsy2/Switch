import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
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
          .loggedIn => HomeScreen(session: session),
          // The app opened without internet. The driver stays logged in.
          .unreachable => Scaffold(body: TryAgain(onPressed: session.restore)),
        },
      ),
    );
  }
}
