import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../theme.dart';
import 'coupon.dart';

/// The list of rewards for one bill. Nothing changes until the driver taps the button.
class RewardChooser extends StatefulWidget {
  const RewardChooser({
    super.key,
    required this.rewards,
    required this.chosen,
    required this.onDone,
  });

  final List<BillReward> rewards;

  /// Null for no reward.
  final BillReward? chosen;
  final ValueChanged<BillReward?> onDone;

  @override
  State<RewardChooser> createState() => _RewardChooserState();
}

class _RewardChooserState extends State<RewardChooser> {
  late BillReward? _chosen = widget.chosen;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<BillReward?>(
      groupValue: _chosen,
      onChanged: (reward) => setState(() => _chosen = reward),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          for (final option in widget.rewards)
            _Option(
              value: option,
              isChosen: option == _chosen,
              title: discountName(option.reward.discount),
              below: 'Use by ${dayAndMonth(option.reward.useBy)}',
              centsOff: option.centsOff,
            ),
          _Option(
            value: null,
            isChosen: _chosen == null,
            title: 'No reward',
            below: 'Keep them for later',
          ),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: () => widget.onDone(_chosen),
            child: Text(_chosen == null ? 'Use no reward' : 'Use this reward'),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.value,
    required this.isChosen,
    required this.title,
    required this.below,
    this.centsOff,
  });

  final BillReward? value;
  final bool isChosen;
  final String title;
  final String below;
  final int? centsOff;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RadioListTile<BillReward?>(
      value: value,
      activeColor: inkColor,
      contentPadding: const .only(left: 6, right: 16),
      shape: RoundedRectangleBorder(
        borderRadius: .circular(14),
        side: isChosen
            ? const BorderSide(color: inkColor, width: 2)
            : BorderSide(color: colors.outlineVariant),
      ),
      title: Text(title),
      subtitle: Text(below),
      secondary: switch (centsOff) {
        final cents? => Text(
          '−${formatCents(cents)}',
          style: TextStyle(
            color: colors.primary,
            fontSize: 14,
            fontWeight: .w600,
          ),
        ),
        null => null,
      },
    );
  }
}
