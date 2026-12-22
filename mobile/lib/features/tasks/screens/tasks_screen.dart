import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/driver_task.dart';
import '../widgets/task_widgets.dart';

const _heading = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink);

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _tasks = [...sampleTasks];

  Future<void> _invite() async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: t.inviteMessage(sampleInvite.code)));
    messenger.showSnackBar(SnackBar(content: Text(t.inviteCopied)));
  }

  // ponytail: claims live in memory; POST the claim when the API supports it.
  void _claim(DriverTask task) {
    final t = AppLocalizations.of(context)!;
    HapticFeedback.mediumImpact();
    setState(() => _tasks[_tasks.indexOf(task)] = task.claim());
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${t.claimed} · ${task.reward(t)}')));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final hero = nextReward(_tasks);
    final active = _tasks.where((x) => !x.claimed && x != hero).toList();
    final claimed = _tasks.where((x) => x.claimed).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Colors.white,
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.zero,
              children: [
                _header(t, hero, claimed.length),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(t.inviteTitle, style: _heading),
                      Text(
                        t.inviteBody,
                        style: const TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      const ReferralSteps(),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _invite,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(t.inviteButton, style: buttonText),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.inviteEarned(
                          sampleInvite.switched,
                          formatCents(sampleInvite.earnedCents),
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.greenDark,
                        ),
                      ),
                      if (active.isNotEmpty) ...[
                        const SizedBox(height: 32),
                        Text(t.inProgress, style: _heading),
                        for (final (i, task) in active.indexed) ...[
                          if (i > 0) const Divider(height: 1, color: AppColors.line),
                          TaskRow(
                            task: task,
                            onFindStation: task.kind == TaskKind.charging
                                ? () => AppNavigator.goTab(AppTab.charge)
                                : null,
                          ),
                        ],
                      ],
                      const SizedBox(height: 24),
                      Text(t.completed, style: _heading),
                      const SizedBox(height: 8),
                      for (final task in claimed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              const Icon(Icons.check, size: 20, color: AppColors.green),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        task.title(context),
                                        style: const TextStyle(fontSize: 15, color: AppColors.ink),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        task.reward(t),
                                        textAlign: TextAlign.end,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            // Keeps the status bar readable while the list scrolls under it.
            Container(height: MediaQuery.paddingOf(context).top, color: AppColors.forest),
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations t, DriverTask? hero, int done) => Container(
    decoration: const BoxDecoration(
      color: AppColors.forest,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                t.tabTasks,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              t.tasksSummary(done, _tasks.where((x) => x.claimable).length),
              style: const TextStyle(fontSize: 14, color: Color(0xFFBFE0CF)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutQuart,
          alignment: Alignment.topCenter,
          child: RewardHero(task: hero, onClaim: () => _claim(hero!)),
        ),
      ],
    ),
  );
}
