import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';

/// "Drive 500 km"
String taskTitle(TaskType type, int goal) => switch (type) {
  .trips => 'Finish $goal trips',
  .distance => 'Drive $goal km',
};

/// "20% off one charge (up to $2)" or "$1 off one charge"
String discountText(Discount discount) => switch (discount.type) {
  .percent =>
    '${double.parse(discount.amount).round()}% off one charge '
        '(up to ${formatDollars(discount.max!)})',
  .dollars => '${formatDollars(discount.amount)} off one charge',
};

/// One task: the goal, how far the driver is, and what they get.
class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.task, required this.onClaim});

  final DriverTask task;

  /// Null while a claim is being saved.
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unit = switch (task.type) {
      .trips => 'trips',
      .distance => 'km',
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
                  child: Text(
                    taskTitle(task.type, task.goal),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (task.isClaimed)
                  Text(
                    'Claimed ✓',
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
            Text('Reward: ${discountText(task.discount)}'),
            Text(
              '${task.hasEnded ? 'Ended' : 'Ends'} ${dayAndMonth(task.endsOn)}',
              style: theme.textTheme.bodySmall,
            ),
            if (task.canClaim)
              FilledButton(onPressed: onClaim, child: const Text('Claim')),
          ],
        ),
      ),
    );
  }
}
