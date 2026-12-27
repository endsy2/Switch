import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../session.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/coupon.dart';
import '../widgets/grey_box.dart';
import '../widgets/task_card.dart';
import '../widgets/try_again.dart';

/// The discounts this driver claimed. Opened from Me.
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key, required this.session});

  final Session session;

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  /// Null until they are loaded.
  List<Reward>? _rewards;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Reward>? rewards;
    try {
      rewards = await widget.session.call(widget.session.api.rewards);
    } on Exception {
      // Shows the button to try again.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() {
      _failed = rewards == null;
      _rewards = rewards ?? _rewards;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My rewards')),
      body: switch (_rewards) {
        _ when _failed => TryAgain(onPressed: _load),
        null => const Center(child: CircularProgressIndicator()),
        final rewards => RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const .all(16),
            // Pulling down also works when the list is short.
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (rewards.isEmpty)
                const Padding(
                  padding: .all(24),
                  child: Text(
                    'No rewards yet. Finish a task to claim one.',
                    textAlign: .center,
                  ),
                )
              else
                const NoteBox(
                  icon: Icons.info_outline,
                  text:
                      "You can't use rewards at a station yet. We will tell you "
                      'when you can.',
                ),
              for (final reward in rewards)
                Padding(
                  padding: const .only(top: 16),
                  child: _RewardCard(reward),
                ),
            ],
          ),
        ),
      },
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard(this.reward);

  final Reward reward;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final useBy = dayAndMonth(reward.useBy);
    return Opacity(
      opacity: reward.hasExpired ? 0.5 : 1,
      child: Coupon(
        discount: reward.discount,
        child: Column(
          mainAxisAlignment: .center,
          crossAxisAlignment: .start,
          children: [
            Text(
              taskTitle(reward.taskType, reward.goal),
              style: theme.textTheme.titleMedium,
            ),
            Text(
              '${reward.hasExpired ? 'Expired on' : 'Use by'} $useBy',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
