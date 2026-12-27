import 'package:material_ui/material_ui.dart';

/// Tasks earn discounts on charging, so they are only for drivers with an EV.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key, required this.hasEv, required this.onApply});

  final bool hasEv;

  /// Opens the Loan tab.
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    // The backend must refuse too when it sends tasks. This only hides them.
    if (hasEv) return const Center(child: Text('No tasks yet'));
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const .all(24),
        child: Column(
          spacing: 16,
          children: [
            Icon(Icons.lock, size: 48, color: theme.colorScheme.primary),
            Text(
              'Tasks are for EV drivers',
              style: theme.textTheme.titleLarge,
              textAlign: .center,
            ),
            const Text(
              'Do tasks to get discounts on charging. They open when your EV '
              'loan starts.',
              textAlign: .center,
            ),
            FilledButton(
              onPressed: onApply,
              child: const Text('Apply for an EV loan'),
            ),
          ],
        ),
      ),
    );
  }
}
