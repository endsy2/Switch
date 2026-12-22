import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/cell_bar.dart';
import '../data/driver_task.dart';

const _onDark = Color(0xFFBFE0CF);

extension TaskText on DriverTask {
  String title(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'km' ? titleKm : titleEn;

  String get amount => discountPct > 0 ? '$discountPct%' : formatCents(creditCents);

  String amountLabel(AppLocalizations t) => discountPct > 0 ? t.rewardOff : t.rewardCredit;

  String reward(AppLocalizations t) =>
      discountPct > 0 ? t.discount(discountPct) : t.chargingCredit(formatCents(creditCents));

  String count(AppLocalizations t) =>
      '$progress/$goal${kind == TaskKind.distance ? ' ${t.km}' : ''}';
}

/// The reward closest to the driver's hand: ready to claim, or the next one to earn.
class RewardHero extends StatelessWidget {
  const RewardHero({super.key, required this.task, required this.onClaim});
  final DriverTask? task;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final task = this.task;
    if (task == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(
          t.allClaimed,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              task.amount,
              textScaler: TextScaler.noScaling, // already 92 px
              style: const TextStyle(
                fontSize: 92,
                height: 1.05,
                letterSpacing: -3,
                fontWeight: FontWeight.w700,
                color: AppColors.mango,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.amountLabel(t), style: const TextStyle(fontSize: 15, color: _onDark)),
                    Text(
                      task.title(context),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        CellBar(
          filled: task.cellsOn,
          total: task.cells,
          height: 34,
          on: AppColors.mango,
          off: const Color(0xFF1C5744),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                task.count(t),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            Flexible(
              child: Text(
                task.done
                    ? t.done
                    : '${t.remaining(task.goal - task.progress)} · ${t.daysLeft(task.daysLeft)}',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 15, color: _onDark),
              ),
            ),
          ],
        ),
        if (task.claimable) ...[
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onClaim,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.mango,
              foregroundColor: AppColors.forest,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(t.claim(task.reward(t)), style: buttonText),
          ),
        ],
      ],
    );
  }
}

/// Referral bonus per vehicle, drawn to scale: a car pays over three times a moto.
class ReferralSteps extends StatelessWidget {
  const ReferralSteps({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final steps = [
      (Icons.two_wheeler, t.vehicleMoto, referralBonusCents.moto, const Color(0xFFCDEFDB)),
      (
        Icons.electric_rickshaw,
        t.vehicleTuktuk,
        referralBonusCents.tuktuk,
        const Color(0xFF7FD9A6),
      ),
      (Icons.directions_car, t.vehicleCar, referralBonusCents.car, AppColors.mango),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, (icon, label, cents, color)) in steps.indexed) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: MergeSemantics(
              child: Column(
                children: [
                  Icon(icon, size: 34, color: AppColors.forest),
                  Text(label, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                  const SizedBox(height: 6),
                  Container(
                    constraints: BoxConstraints(minHeight: 30 + cents / 100 * 1.9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      formatCents(cents),
                      style: TextStyle(
                        fontSize: 20 + cents / 500,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class TaskRow extends StatelessWidget {
  const TaskRow({super.key, required this.task, this.onFindStation});
  final DriverTask task;
  final VoidCallback? onFindStation;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  task.title(context),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  task.reward(t),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CellBar(
            filled: task.cellsOn,
            total: task.cells,
            height: 18,
            on: AppColors.greenBright,
            off: AppColors.line,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                task.count(t),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Expanded(
                child: Text(
                  '  ·  ${t.remaining(task.goal - task.progress)}  ·  ${t.daysLeft(task.daysLeft)}',
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ),
            ],
          ),
          if (onFindStation != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onFindStation,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 44),
                ),
                icon: const Icon(Icons.bolt, size: 20),
                label: Text(t.findStation, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}
