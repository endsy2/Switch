import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/ev.dart';
import '../data/loan_application.dart';
import '../widgets/loan_widgets.dart';

/// Loan step 5: what each picked bank would cost next to the driver's own earnings, then send.
/// Opened with the filled-in [LoanApplication].
class LoanEstimateScreen extends StatelessWidget {
  const LoanEstimateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final application = ModalRoute.of(context)!.settings.arguments! as LoanApplication;
    return Scaffold(
      appBar: AppBar(title: Text(t.estimateTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepHeader(5),
          Text(
            application.ev.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          for (final bank in application.banks.keys)
            _BankEstimate(bank: bank, application: application),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: t.sendApplication,
        onPressed: () {
          currentApplication.value = application.copyWith(sentAt: DateTime.now());
          AppNavigator.goTab(AppTab.loan); // closes the steps; the tab now shows the tracker
        },
      ),
    );
  }
}

class _BankEstimate extends StatelessWidget {
  const _BankEstimate({required this.bank, required this.application});
  final Bank bank;
  final LoanApplication application;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final details = application.details;
    final quote = bank.quotes[application.ev.name]!;
    final left = details.leftAfter(quote);
    final fee = bank.feeCents;
    // Suggest a cheaper EV only when one would really fit these earnings.
    final cheaperFits = sampleEvs.any(
      (ev) =>
          ev.priceCents < application.ev.priceCents &&
          details.leftAfter(bank.quotes[ev.name]!) >= 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(bank.name, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
        const SizedBox(height: 20),
        Text(t.eachMonth, style: loanHeading),
        ..._rows([
          (t.yourEarnings, formatCents(details.incomeCents)),
          (t.otherLoansShort, '− ${formatCents(details.otherLoansCents)}'),
          (t.thisLoan, '− ${formatCents(quote.monthlyCents)}'),
        ]),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                left < 0 ? t.shortBy : t.leftForYou,
                style: const TextStyle(fontSize: 15, color: AppColors.muted),
              ),
              Text(
                formatCents(left.abs()),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: left < 0 ? Theme.of(context).colorScheme.error : AppColors.greenDark,
                ),
              ),
              if (left < 0)
                Text(
                  cheaperFits ? t.shortTryCheaper : t.shortBankDecides,
                  style: const TextStyle(fontSize: 14, color: AppColors.ink),
                ),
            ],
          ),
        ),
        Text(t.loanNote, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        const SizedBox(height: 28),
        Text(t.loanTermsTitle, style: loanHeading),
        ..._rows([
          (t.payUpfront, formatCents(quote.upfrontCents)),
          (t.termInterest, t.perYear(bank.interest)),
          (t.termDeposit, t.ofPrice(bank.depositPct)),
          (t.termFee, fee == null ? t.askBank : formatCents(fee)),
          (t.termLength, t.upToMonths(bank.months)),
        ]),
        const SizedBox(height: 28),
      ],
    );
  }

  List<Widget> _rows(List<(String, String)> rows) => [
    for (final (i, (label, value)) in rows.indexed) ...[
      if (i > 0) const Divider(height: 1, color: AppColors.line),
      TermRow(label: label, value: value),
    ],
  ];
}
