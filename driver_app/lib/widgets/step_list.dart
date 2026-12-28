import 'package:material_ui/material_ui.dart';

import '../theme.dart';

enum StepMark { done, now, later, failed }

class LoanStep {
  const LoanStep(this.mark, this.title, [this.details]);

  final StepMark mark;
  final String title;

  /// Smaller grey text below the title.
  final String? details;
}

/// Steps from top to bottom, joined by a line, like tracking a delivery.
class StepList extends StatelessWidget {
  const StepList(this.steps, {super.key});

  final List<LoanStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, step) in steps.indexed)
          _StepRow(step, isLast: index == steps.length - 1),
      ],
    );
  }
}

/// The same steps from left to right, with only their titles.
class StepLine extends StatelessWidget {
  const StepLine(this.steps, {super.key});

  final List<LoanStep> steps;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    /// Half of the line between two dots. The other half is in the next column.
    Widget half({required bool visible, required bool isDone}) => Expanded(
      child: Container(
        height: 2,
        color: switch (visible) {
          false => null,
          true => isDone ? inkColor : colors.outlineVariant,
        },
      ),
    );

    // Very big letters would break the words in the middle.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          for (final (index, step) in steps.indexed)
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      half(
                        visible: index > 0,
                        isDone: index > 0 && steps[index - 1].mark == .done,
                      ),
                      _Mark(step.mark),
                      half(
                        visible: index < steps.length - 1,
                        isDone: step.mark == .done,
                      ),
                    ],
                  ),
                  Text(
                    step.title,
                    // Someone who can't see the colours hears where they are.
                    semanticsLabel: step.mark == .now
                        ? '${step.title}, now'
                        : null,
                    textAlign: .center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: step.mark == .now ? .w700 : null,
                      color: step.mark == .later
                          ? colors.onSurfaceVariant
                          : inkColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(this.step, {required this.isLast});

  final LoanStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // So the line is as long as the text next to it.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Column(
            children: [
              _Mark(step.mark),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const .symmetric(vertical: 2),
                    color: step.mark == .done
                        ? inkColor
                        : colors.outlineVariant,
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: .only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    step.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: switch (step.mark) {
                        .done || .now => inkColor,
                        .later => colors.onSurfaceVariant,
                        .failed => colors.error,
                      },
                    ),
                  ),
                  if (step.details case final details?)
                    Text(
                      details,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A plain dot. Only its colour changes.
class _Mark extends StatelessWidget {
  const _Mark(this.mark);

  final StepMark mark;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 14,
      height: 14,
      // In the middle of the first line of text.
      margin: const .all(5),
      decoration: BoxDecoration(
        shape: .circle,
        color: switch (mark) {
          .done => inkColor,
          .now => brandColor,
          .later => colors.outlineVariant,
          .failed => colors.error,
        },
      ),
    );
  }
}
