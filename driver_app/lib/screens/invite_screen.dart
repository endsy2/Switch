import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/big_number.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/grey_box.dart';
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invite a friend'),
        backgroundColor: brandColor,
      ),
      body: switch (_invites) {
        _ when _failed => TryAgain(onPressed: _load),
        null => const Center(child: CircularProgressIndicator()),
        final invites => RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: .zero,
            // Pulling down also works when everything fits on the screen.
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              BigNumber(
                above: 'Get',
                dollars: invites.dollarsPerFriend,
                below: 'for each friend who gets an EV loan',
                children: [
                  Text(
                    'Your code',
                    textAlign: .center,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  CustomPaint(
                    painter: _DashedBox(theme.colorScheme.outline),
                    child: Padding(
                      padding: const .symmetric(horizontal: 12, vertical: 16),
                      child: FittedBox(
                        fit: .scaleDown,
                        child: Text(
                          invites.code,
                          style: theme.textTheme.displaySmall?.copyWith(
                            letterSpacing: 6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _share(invites.code),
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: _Count(invites.usedCode, 'Used your code'),
                      ),
                      Expanded(
                        child: _Count(invites.gotLoan, 'Got an EV loan'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      },
    );
  }
}

/// How many friends did something.
class _Count extends StatelessWidget {
  const _Count(this.friends, this.label);

  final int friends;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GreyBox(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text('$friends', style: theme.textTheme.headlineMedium),
          Text(
            label,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// A line of small dashes around the code, like a coupon to cut out.
class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const .circular(16),
    );
    final paint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = 1.5;
    final line = (Path()..addRRect(box)).computeMetrics().single;
    for (var start = 0.0; start < line.length; start += 10) {
      canvas.drawPath(line.extractPath(start, start + 6), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}
