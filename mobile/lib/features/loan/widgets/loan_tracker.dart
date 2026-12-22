import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/loan_application.dart';
import 'add_papers.dart';
import 'loan_widgets.dart';

/// Shown in the Loan tab after applying: each bank's answer, the papers and the driver's details.
class LoanTracker extends StatelessWidget {
  const LoanTracker({super.key, required this.application});
  final LoanApplication application;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final sentAt = application.sentAt;
    final visit = application.visit;
    final docs = application.docs;
    return Material(
      color: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.yourApplication,
                  style: const TextStyle(fontSize: 15, color: Color(0xFFBFE0CF)),
                ),
                Text(
                  application.ev.name,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (sentAt != null)
                  Text(
                    t.sentOn(formatDate(sentAt)),
                    style: const TextStyle(fontSize: 14, color: Color(0xFFBFE0CF)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (visit != null) ...[_VisitCard(visit), const SizedBox(height: 24)],
                Text(t.bankAnswers, style: loanHeading),
                const SizedBox(height: 12),
                for (final MapEntry(:key, :value) in application.banks.entries)
                  _BankCard(bank: key, answer: value, application: application),
                const SizedBox(height: 16),
                Text(t.papersTitle, style: loanHeading),
                Text(
                  t.papersCount(docs.length - application.papersMissing, docs.length),
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
                for (final doc in docs) _PaperRow(doc: doc, application: application),
                const SizedBox(height: 16),
                _Details(application.details),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with a border, used for answers and the visit.
class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line, width: 2),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.bank, required this.answer, required this.application});
  final Bank bank;
  final BankAnswer answer;
  final LoanApplication application;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final (icon, color, label) = switch (answer.status) {
      LenderStatus.pending => (Icons.schedule, AppColors.muted, t.statusPending),
      LenderStatus.docsRequested => (Icons.upload_file, AppColors.forest, t.statusDocs),
      LenderStatus.offered => (Icons.check_circle, AppColors.green, t.statusOffered),
      LenderStatus.declined => (Icons.cancel_outlined, AppColors.muted, t.statusDeclined),
    };
    final quote = bank.quotes[application.ev.name]!;
    final needs = answer.needs;
    return _Card(
      children: [
        Text(
          bank.name,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        const SizedBox(height: 6),
        _line(icon, color, label),
        ...switch (answer.status) {
          LenderStatus.pending => [
            if (application.papersMissing > 0)
              _line(Icons.warning_amber, AppColors.ink, t.papersMissing(application.papersMissing)),
          ],
          LenderStatus.docsRequested => [
            if (needs != null) ...[
              const SizedBox(height: 8),
              Text(needs.label(t), style: const TextStyle(fontSize: 16, color: AppColors.ink)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _addPapers(context, needs),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.add, size: 20),
                label: Text(t.addFile),
              ),
            ],
          ],
          LenderStatus.offered => [
            const SizedBox(height: 6),
            TermRow(label: t.payUpfront, value: formatCents(quote.upfrontCents)),
            const Divider(height: 1, color: AppColors.line),
            TermRow(label: t.payMonthly, value: formatCents(quote.monthlyCents)),
            if (application.visit == null) ...[
              const SizedBox(height: 8),
              _button(t.acceptOffer, () => AppNavigator.push(AppRoutes.loanVisit, args: bank)),
            ],
          ],
          LenderStatus.declined => [
            const SizedBox(height: 8),
            Text(t.declinedNote, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 10),
            _button(t.applyAgain, () => currentApplication.value = null),
          ],
        },
        // Debug builds only: lets us see each answer, as no bank is connected yet.
        if (kDebugMode && application.visit == null) _TestAnswers(bank: bank, answer: answer),
      ],
    );
  }

  Widget _line(IconData icon, Color color, String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ],
    ),
  );

  Widget _button(String label, VoidCallback onPressed) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Text(label, style: buttonText, textAlign: TextAlign.center),
  );
}

class _TestAnswers extends StatelessWidget {
  const _TestAnswers({required this.bank, required this.answer});
  final Bank bank;
  final BankAnswer answer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('TEST', style: TextStyle(fontSize: 12, color: AppColors.muted)),
        for (final s in LenderStatus.values)
          ChoiceChip(
            label: Text(s.name, style: const TextStyle(fontSize: 12)),
            showCheckmark: false,
            selected: s == answer.status,
            onSelected: (_) => currentApplication.value = currentApplication.value?.withAnswer(
              bank,
              (status: s, needs: s == LenderStatus.docsRequested ? BankDoc.income : null),
            ),
          ),
      ],
    ),
  );
}

Future<void> _addPapers(BuildContext context, BankDoc doc) async {
  final files = await choosePapers(context);
  if (files.isEmpty) return;
  currentApplication.value = currentApplication.value?.withPapers(doc, files);
}

class _PaperRow extends StatelessWidget {
  const _PaperRow({required this.doc, required this.application});
  final BankDoc doc;
  final LoanApplication application;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final count = application.papers[doc]?.length ?? 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        count > 0 ? Icons.check_circle : Icons.radio_button_unchecked,
        color: count > 0 ? AppColors.green : AppColors.muted,
      ),
      title: Text(doc.label(t)),
      subtitle: count > 0 ? Text(t.filesCount(count)) : null,
      trailing: IconButton(
        tooltip: count > 0 ? t.addAnother : t.addFile,
        onPressed: () => _addPapers(context, doc),
        icon: const Icon(Icons.add_circle_outline, color: AppColors.green),
      ),
    );
  }
}

/// What the driver filled in. Closed at first, so the ID number is not on show.
class _Details extends StatelessWidget {
  const _Details(this.details);
  final LoanDetails details;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      title: Text(t.detailsTitle, style: loanHeading),
      subtitle: Text('${t.fullName}: ${details.fullName}'),
      children: [
        for (final (label, value) in [
          (t.birthDate, formatDate(details.birthDate)),
          (t.idNumber, details.idNumber),
          (t.maritalStatus, details.married ? t.married : t.single),
          (t.address, '${details.commune}, ${details.district}, ${details.province}'),
          (t.yearsDriving, '${details.yearsDriving}'),
          (t.yourEarnings, formatCents(details.incomeCents)),
          (t.otherLoansShort, formatCents(details.otherLoansCents)),
        ])
          TermRow(label: label, value: value),
      ],
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard(this.visit);
  final BranchVisit visit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _Card(
      children: [
        Text(t.yourVisit, style: loanHeading),
        TermRow(label: t.branch, value: '${visit.bank.name} · ${visit.branch}'),
        const Divider(height: 1, color: AppColors.line),
        TermRow(label: t.day, value: formatDate(visit.at)),
        const Divider(height: 1, color: AppColors.line),
        TermRow(label: t.time, value: TimeOfDay.fromDateTime(visit.at).format(context)),
        const SizedBox(height: 6),
        Text(t.bringPapers, style: const TextStyle(fontSize: 15, color: AppColors.ink)),
      ],
    );
  }
}
