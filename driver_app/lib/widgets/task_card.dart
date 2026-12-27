import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../theme.dart';
import 'coupon.dart';

/// "Drive 500 km"
String taskTitle(TaskType type, int goal) => switch (type) {
  .trips => 'Finish $goal trips',
  .distance => 'Drive $goal km',
};

/// One task as a coupon, with the goal and how far the driver is. Green when it is
/// ready to claim.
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
    return Coupon(
      discount: task.discount,
      color: task.canClaim ? brandColor : boxColor,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(
            taskTitle(task.type, task.goal),
            style: theme.textTheme.titleMedium,
          ),
          LinearProgressIndicator(
            value: min(task.progress / task.goal, 1),
            minHeight: 9,
            borderRadius: .circular(5),
            color: inkColor,
            backgroundColor: inkColor.withValues(alpha: 0.12),
          ),
          // On two lines if the numbers are long.
          Wrap(
            alignment: .spaceBetween,
            spacing: 12,
            children: [
              Text(
                '${task.progress} of ${task.goal} $unit',
                style: theme.textTheme.bodySmall?.copyWith(fontWeight: .w600),
              ),
              Text(
                '${task.hasEnded ? 'Ended' : 'Ends'} ${dayAndMonth(task.endsOn)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          if (task.isClaimed)
            Text(
              'Claimed ✓',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: .bold,
              ),
            ),
          if (task.canClaim)
            FilledButton(onPressed: onClaim, child: const Text('Claim')),
        ],
      ),
    );
  }
}
