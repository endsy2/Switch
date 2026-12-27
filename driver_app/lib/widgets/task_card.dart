import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';

/// Turns a reward into "20% off one charge (up to $2)" or "$1 off one charge".
String rewardText(DriverTask task) => switch (task.rewardType) {
  .percent =>
    '${double.parse(task.rewardAmount).round()}% off one charge '
        '(up to ${formatDollars(task.rewardMax!)})',
  .dollars => '${formatDollars(task.rewardAmount)} off one charge',
};

/// One task: the goal, how far the driver is, and what they get.
class TaskCard extends StatelessWidget {
  const TaskCard(this.task, {super.key});

  final DriverTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, unit) = switch (task.type) {
      .trips => ('Finish ${task.goal} trips', 'trips'),
      .distance => ('Drive ${task.goal} km', 'km'),
    };
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (task.isDone)
                  Text(
                    'Done ✓',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: .bold,
                    ),
                  ),
              ],
            ),
            LinearProgressIndicator(
              value: min(task.progress / task.goal, 1),
              minHeight: 8,
              borderRadius: .circular(4),
            ),
            Text('${task.progress} of ${task.goal} $unit'),
            Text('Reward: ${rewardText(task)}'),
            Text(
              '${task.hasEnded ? 'Ended' : 'Ends'} ${dayAndMonth(task.endsOn)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
