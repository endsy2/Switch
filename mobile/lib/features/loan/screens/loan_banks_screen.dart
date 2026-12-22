import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/ev.dart';
import '../widgets/loan_widgets.dart';

/// Loan step 2: tap a bank to see the papers it needs, then choose it there. Opened with the picked [Ev].
class LoanBanksScreen extends StatefulWidget {
  const LoanBanksScreen({super.key});

  @override
  State<LoanBanksScreen> createState() => _LoanBanksScreenState();
}

class _LoanBanksScreenState extends State<LoanBanksScreen> {
  final _picked = <Bank>{};

  Future<void> _open(Bank bank) async {
    final choose = await AppNavigator.push(
      AppRoutes.loanBankInfo,
      args: (bank: bank, picked: _picked.contains(bank)),
    );
    if (choose is! bool || !mounted) return; // went back without choosing
    setState(() => choose ? _picked.add(bank) : _picked.remove(bank));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ev = ModalRoute.of(context)!.settings.arguments! as Ev;
    return Scaffold(
      appBar: AppBar(title: Text(t.pickBanks)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepHeader(2),
          Text(t.pickBanksBody, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
          const SizedBox(height: 16),
          for (final bank in sampleBanks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BankRow(bank: bank, picked: _picked.contains(bank), onTap: () => _open(bank)),
            ),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: t.next,
        onPressed: _picked.isEmpty
            ? null
            : () => AppNavigator.push(AppRoutes.loanPapers, args: (ev: ev, banks: [..._picked])),
      ),
    );
  }
}

class _BankRow extends StatelessWidget {
  const _BankRow({required this.bank, required this.picked, required this.onTap});
  final Bank bank;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: picked ? AppColors.mango : AppColors.line, width: 3),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      minTileHeight: 72,
      leading: const Icon(Icons.account_balance_outlined, color: AppColors.forest),
      title: Text(
        bank.name,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink),
      ),
      subtitle: picked ? Text(AppLocalizations.of(context)!.chosen) : null,
      trailing: picked
          ? const Icon(Icons.check_circle, color: AppColors.forest)
          : const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    ),
  );
}
