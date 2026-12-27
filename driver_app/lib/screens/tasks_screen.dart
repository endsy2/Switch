import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../widgets/task_card.dart';
import '../widgets/try_again.dart';

/// Tasks earn discounts on charging, so they are only for drivers with an EV.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key, required this.session, required this.onApply});

  final Session session;

  /// Opens the Loan tab.
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    // The backend refuses to send tasks too. This only explains why.
    return session.driver?.hasEv ?? false
        ? _TaskList(session: session)
        : _Locked(onApply: onApply);
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.onApply});

  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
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

class _TaskList extends StatefulWidget {
  const _TaskList({required this.session});

  final Session session;

  @override
  State<_TaskList> createState() => _TaskListState();
}

class _TaskListState extends State<_TaskList> {
  late Future<List<DriverTask>> _tasks = _load();
  late final AppLifecycleListener _lifecycle;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    // Also loads again when the driver comes back from another app.
    _lifecycle = AppLifecycleListener(onResume: _reload);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<List<DriverTask>> _load() =>
      widget.session.call(widget.session.api.tasks);

  Future<void> _reload() async {
    final tasks = _load();
    // Needs { }: setState doesn't accept a function that returns a Future.
    setState(() {
      _tasks = tasks;
    });
    // Keeps the pull-to-refresh circle until the answer is here.
    await tasks.then((_) {}, onError: (_) {});
  }

  Future<void> _claim(DriverTask task) async {
    setState(() => _claiming = true);
    final error = await widget.session.claim(task);
    // They may have left this tab while it was saving.
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Your reward is in Me, under My rewards.'),
      ),
    );
    // Without internet, the tasks on the screen stay.
    if (error != unreachableMessage) await _reload();
    if (mounted) setState(() => _claiming = false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _tasks,
      builder: (context, snapshot) {
        // While refreshing, the tasks already on screen stay visible.
        if (snapshot.connectionState != .done && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return TryAgain(onPressed: _reload);
        final tasks = snapshot.requireData;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const .all(16),
            // Pulling down also works when the list is short.
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (tasks.isEmpty)
                const Padding(
                  padding: .all(24),
                  child: Text(
                    'No tasks yet. Check back soon.',
                    textAlign: .center,
                  ),
                )
              else
                Padding(
                  padding: const .only(bottom: 16),
                  child: Text(
                    'Finish a task, get a discount on charging.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              for (final task in tasks)
                Padding(
                  padding: const .only(bottom: 16),
                  child: TaskCard(
                    task: task,
                    onClaim: _claiming ? null : () => _claim(task),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
