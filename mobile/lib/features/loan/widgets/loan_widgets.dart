import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/cell_bar.dart';
import '../data/bank.dart';
import '../data/ev.dart';

const loanHeading = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink);

/// 5 March 1990 -> "05/03/1990", the order used in Cambodia.
String formatDate(DateTime d) =>
    '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}/${d.year}';

/// One loan term: label on the left, value on the right.
class TermRow extends StatelessWidget {
  const TermRow({super.key, required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(label, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
        ),
      ],
    ),
  );
}

/// A numbered step in "How it works".
class LoanStep extends StatelessWidget {
  const LoanStep({super.key, required this.number, required this.text});
  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.forest,
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling, // must fit the circle
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 16, color: AppColors.ink)),
        ),
      ],
    ),
  );
}

/// An EV the driver can pick. Mango marks the selected one, with a tick so colour is not the only cue.
class EvCard extends StatelessWidget {
  const EvCard({super.key, required this.ev, required this.selected, required this.onTap});
  final Ev ev;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: selected ? AppColors.mango : AppColors.line, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.directions_car, size: 34, color: AppColors.forest),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ev.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${t.evPrice} ${formatCents(ev.priceCents)}',
                            style: const TextStyle(fontSize: 14, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: selected ? AppColors.forest : AppColors.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 2 of 5" with one battery cell per step.
class StepHeader extends StatelessWidget {
  const StepHeader(this.step, {super.key});
  static const total = 5;
  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CellBar(
          filled: step,
          total: total,
          height: 12,
          on: AppColors.greenBright,
          off: AppColors.line,
        ),
        const SizedBox(height: 6),
        Text(
          AppLocalizations.of(context)!.stepOf(step, total),
          style: const TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ],
    ),
  );
}

/// The main button at the bottom of each loan step. Off when [onPressed] is null.
class LoanBottomButton extends StatelessWidget {
  const LoanBottomButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, style: buttonText),
    ),
  );
}

extension BankDocText on BankDoc {
  String label(AppLocalizations t) => switch (this) {
    BankDoc.idCard => t.docIdCard,
    BankDoc.familyBook => t.docFamilyBook,
    BankDoc.income => t.docIncome,
    BankDoc.bills => t.docBills,
    BankDoc.address => t.docAddress,
  };
}
