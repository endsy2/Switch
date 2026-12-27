import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../session.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.session});

  final Session session;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    if (_busy) return;
    if (_phone.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your phone number and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.session.login(_phone.text, _password.text);
    // After a successful login this screen is already gone.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion(
      // Black clock and battery icons on the green.
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: brandColor,
        // Fills the screen, and scrolls when the keyboard makes it too small.
        body: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Expanded(child: _Welcome(isSmall: isTyping)),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: .vertical(top: .circular(28)),
                    ),
                    child: SafeArea(top: false, child: _form(theme)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(ThemeData theme) {
    return Center(
      heightFactor: 1,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const .fromLTRB(20, 28, 20, 32),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              Text(
                'Log in to your driver account',
                style: theme.textTheme.titleMedium,
              ),
              TextField(
                controller: _phone,
                enabled: !_busy,
                keyboardType: .phone,
                textInputAction: .next,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '012 345 678',
                ),
              ),
              TextField(
                controller: _password,
                enabled: !_busy,
                obscureText: !_showPassword,
                textInputAction: .done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _logIn(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              FilledButton(
                onPressed: _busy ? null : _logIn,
                child: Text(_busy ? 'Logging in...' : 'Log in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The green top of the page: the logo, the name and what Switch is for.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.isSmall});

  /// Only the name while the keyboard is open, so the Log in button still fits.
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall;
    return SafeArea(
      bottom: false,
      child: Center(
        child: Container(
          // As wide as the form below it.
          constraints: const BoxConstraints(maxWidth: 400),
          width: double.infinity,
          padding: .symmetric(horizontal: 20, vertical: isSmall ? 12 : 24),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .start,
            spacing: 24,
            children: [
              if (!isSmall) const _Logo(),
              Text(
                'Switch',
                style: style?.copyWith(fontSize: isSmall ? 32 : 52),
              ),
              if (!isSmall)
                Text(
                  'Drive electric.\nSpend less.',
                  style: style?.copyWith(fontSize: 26, height: 1.25),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A switch that is turned on, with a lightning bolt.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 58,
      padding: const .all(6),
      alignment: .centerRight,
      decoration: const ShapeDecoration(
        color: inkColor,
        shape: StadiumBorder(),
      ),
      child: const CircleAvatar(
        radius: 23,
        backgroundColor: Colors.white,
        child: Icon(Icons.bolt, size: 32, color: inkColor),
      ),
    );
  }
}
