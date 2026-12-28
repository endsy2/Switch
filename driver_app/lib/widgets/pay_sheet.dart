import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../screens/paid_screen.dart';
import '../session.dart';
import '../theme.dart';
import 'close_if_logged_out.dart';
import 'coupon.dart';
import 'grab_wallet_label.dart';
import 'money_row.dart';
import 'reward_chooser.dart';
import 'task_card.dart';

/// Marks the pop-up and the Paid page, to find them again.
const _paymentPage = RouteSettings(arguments: 'payment');

/// Opens the pop-up to pay one bill. If another one is still open, for example because
/// the driver tapped the link twice, this one takes its place.
void openPaySheet(BuildContext context, Session session, String billId) {
  Navigator.of(context).popUntil((route) => route.settings != _paymentPage);
  showModalBottomSheet<void>(
    context: context,
    routeSettings: _paymentPage,
    backgroundColor: Colors.white,
    // As high as it needs to be.
    isScrollControlled: true,
    useSafeArea: true,
    // Sliding it away would also work in the middle of paying.
    enableDrag: false,
    builder: (_) => _PaySheet(session: session, billId: billId),
  );
}

enum _Problem {
  notFound,
  offline,

  /// The internet stopped after tapping Pay, so the money may be gone or not.
  maybePaid,
}

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.session, required this.billId});

  final Session session;
  final String billId;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  /// Null until it is loaded.
  Bill? _bill;
  _Problem? _problem;

  /// Never chosen for the driver: they may want to keep it for later.
  BillReward? _reward;
  bool _choosing = false;

  bool _busy = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool triedToPay = false}) async {
    setState(() => _busy = true);
    Bill? bill;
    var problem = _problem ?? _Problem.offline;
    try {
      bill = await widget.session.call(
        (token) => widget.session.api.bill(token, widget.billId),
      );
    } on ApiException catch (error) {
      if (error.statusCode == 404) problem = .notFound;
    } on Exception {
      // Shows the button to try again.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    if (bill?.receipt case final receipt?) return _showPaid(bill!, receipt);

    setState(() {
      _busy = false;
      _problem = bill == null ? problem : null;
      if (bill == null) return;
      final chosen = _reward?.reward.id;
      _bill = bill;
      _reward = bill.rewards
          .where((option) => option.reward.id == chosen)
          .firstOrNull;
      _message = switch (triedToPay) {
        false => null,
        true when chosen != null && _reward == null =>
          "You can't use this reward anymore. You haven't paid yet.",
        true => "You haven't paid yet. Try again.",
      };
    });
  }

  Future<void> _pay(Bill bill) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    Receipt? receipt;
    var refused = false;
    try {
      receipt = await widget.session.call(
        (token) => widget.session.api.pay(
          token,
          bill.id,
          rewardId: _reward?.reward.id,
        ),
      );
    } on ApiException catch (error) {
      refused = error.statusCode < 500;
    } on Exception {
      // No answer, so nobody knows yet.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    if (receipt != null) return _showPaid(bill, receipt);
    // Something changed since the pop-up opened. The new bill shows what.
    if (refused) return _load(triedToPay: true);
    setState(() {
      _busy = false;
      _problem = .maybePaid;
    });
  }

  void _showPaid(Bill bill, Receipt receipt) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        settings: _paymentPage,
        builder: (_) => PaidScreen(bill: bill, receipt: receipt),
      ),
    );
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final bill = _bill;
    final (title, content) = switch (_problem) {
      .notFound => (
        "We can't find this bill",
        _Message(
          text: "Go back to the station's page and tap Switch again.",
          button: 'OK',
          onPressed: _close,
        ),
      ),
      .offline => (
        'Pay for charging',
        _Message(
          text: unreachableMessage,
          button: 'Try again',
          onPressed: _busy ? null : _load,
        ),
      ),
      .maybePaid => (
        "We don't know yet if you paid",
        _Message(
          text:
              'The internet stopped. Check again before you pay another way.'
              "\n\nYou can't pay the same bill twice.",
          button: _busy ? 'Checking...' : 'Check again',
          onPressed: _busy ? null : () => _load(triedToPay: true),
        ),
      ),
      null when bill == null => (
        'Pay for charging',
        const Padding(
          padding: .all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      null when bill!.isPaid => (
        'This bill is already paid',
        _Message(
          text:
              '${bill.stationName} · ${bill.energy} · '
              '${formatCents(bill.total)}'
              '\n\nNothing was taken from your wallet.',
          button: 'OK',
          onPressed: _close,
        ),
      ),
      null when _choosing => (
        'Use a reward',
        RewardChooser(
          rewards: bill!.rewards,
          chosen: _reward,
          onDone: (reward) => setState(() {
            _reward = reward;
            _choosing = false;
            _message = null;
          }),
        ),
      ),
      null => (
        'Pay for charging',
        _BillToPay(
          bill: bill!,
          reward: _reward,
          message: _message,
          isPaying: _busy,
          onChooseReward: () => setState(() => _choosing = true),
          onPay: () => _pay(bill),
        ),
      ),
    };

    final isPaying = _busy && bill != null;
    return PopScope(
      // The back button first goes from the rewards to the bill. While paying, the
      // driver has to see how it ends.
      canPop: !isPaying && !_choosing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isPaying) setState(() => _choosing = false);
      },
      child: SingleChildScrollView(
        padding: const .fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: isPaying
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            content,
          ],
        ),
      ),
    );
  }
}

/// Some words and one button.
class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final String text;
  final String button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const SizedBox(height: 8),
        Text(text),
        const SizedBox(height: 24),
        FilledButton(onPressed: onPressed, child: Text(button)),
      ],
    );
  }
}

/// What the driver pays, with a reward if they want, and the button to pay.
class _BillToPay extends StatelessWidget {
  const _BillToPay({
    required this.bill,
    required this.reward,
    required this.message,
    required this.isPaying,
    required this.onChooseReward,
    required this.onPay,
  });

  final Bill bill;
  final BillReward? reward;
  final String? message;
  final bool isPaying;
  final VoidCallback onChooseReward;
  final VoidCallback onPay;

  /// Null if there is enough money in the wallet.
  String? _needsMore(int toPay) {
    final missing = toPay - bill.balance;
    if (missing <= 0) return null;
    // Only talks about rewards if one of them really helps.
    final aRewardHelps = bill.rewards.any(
      (option) => bill.total - option.centsOff <= bill.balance,
    );
    final orReward = switch (reward) {
      _ when !aRewardHelps => '',
      null => ', or use a reward',
      _ => ', or use another reward',
    };
    return 'You need ${formatCents(missing)} more. '
        'Top up in the Grab app$orReward.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final createdAt = dayAndTime(
      bill.createdAt,
      now: inCambodia(DateTime.now()),
    );
    final centsOff = reward?.centsOff ?? 0;
    final toPay = bill.total - centsOff;
    final needsMore = _needsMore(toPay);
    final problem = needsMore ?? message;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          '${bill.stationName} · ${bill.energy} · $createdAt',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (bill.rewards.isNotEmpty) ...[
          _RewardRow(
            rewards: bill.rewards,
            chosen: reward,
            onTap: isPaying ? null : onChooseReward,
          ),
          const SizedBox(height: 16),
        ],
        MoneyRow('Total', formatCents(bill.total)),
        if (centsOff > 0) ...[
          const SizedBox(height: 12),
          MoneyRow(
            'Reward',
            '−${formatCents(centsOff)}',
            color: colors.primary,
          ),
        ],
        const Divider(height: 28),
        DefaultTextStyle.merge(
          style: theme.textTheme.titleLarge,
          child: MoneyRow('You pay', formatCents(toPay)),
        ),
        const SizedBox(height: 16),
        _Wallet(balance: bill.balance),
        if (problem != null) ...[
          const SizedBox(height: 12),
          Text(problem, style: TextStyle(color: colors.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: isPaying || needsMore != null ? null : onPay,
          child: Text(isPaying ? 'Paying...' : 'Pay ${formatCents(toPay)}'),
        ),
      ],
    );
  }
}

/// "Use a reward", or the reward they chose. Opens the list.
class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.rewards,
    required this.chosen,
    required this.onTap,
  });

  final List<BillReward> rewards;
  final BillReward? chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (title, below) = switch (chosen?.reward) {
      final reward? => (
        discountName(reward.discount),
        taskTitle(reward.taskType, reward.goal),
      ),
      null => ('Use a reward', 'You have ${rewards.length}'),
    };
    return ListTile(
      onTap: onTap,
      tileColor: boxColor,
      shape: RoundedRectangleBorder(borderRadius: .circular(14)),
      leading: const Icon(Icons.sell),
      title: Text(title),
      subtitle: Text(below),
      trailing: const Icon(Icons.expand_more),
    );
  }
}

class _Wallet extends StatelessWidget {
  const _Wallet({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .all(14),
      decoration: BoxDecoration(
        border: .all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: .circular(14),
      ),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Icons.account_balance_wallet),
          const Expanded(child: GrabWalletLabel('Grab wallet')),
          Text(formatCents(balance), style: const TextStyle(fontWeight: .w600)),
        ],
      ),
    );
  }
}
