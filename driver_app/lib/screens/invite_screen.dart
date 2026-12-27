import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/money_row.dart';
import '../widgets/try_again.dart';

/// The driver's code to share with friends. Opened from Me, only with an EV.
class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key, required this.session});

  final Session session;

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  /// Null until it is loaded.
  Invites? _invites;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Invites? invites;
    try {
      invites = await widget.session.call(widget.session.api.invites);
    } on Exception {
      // Shows the button to try again.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() {
      _failed = invites == null;
      _invites = invites ?? _invites;
    });
  }

  /// Opens the phone's own menu, with Telegram, Messenger and so on.
  Future<void> _share(String code) => SharePlus.instance.share(
    ShareParams(
      text:
          'Get an EV loan with Switch. Use my invite code $code the first time '
          'you log in.',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Invite a friend')),
      body: switch (_invites) {
        _ when _failed => TryAgain(onPressed: _load),
        null => const Center(child: CircularProgressIndicator()),
        final invites => RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const .all(24),
            // Pulling down also works when everything fits on the screen.
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text(
                'Get ${formatDollars('${invites.dollarsPerFriend}')} for each '
                'friend who gets an EV loan.',
                style: theme.titleLarge,
              ),
              const SizedBox(height: 32),
              const Text('Your code', textAlign: .center),
              const SizedBox(height: 8),
              Text(
                invites.code,
                textAlign: .center,
                style: theme.displaySmall?.copyWith(letterSpacing: 6),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _share(invites.code),
                icon: const Icon(Icons.share),
                label: const Text('Share'),
              ),
              const SizedBox(height: 32),
              MoneyRow('Used your code', '${invites.usedCode}'),
              const SizedBox(height: 8),
              MoneyRow('Got an EV loan', '${invites.gotLoan}'),
            ],
          ),
        ),
      },
    );
  }
}
