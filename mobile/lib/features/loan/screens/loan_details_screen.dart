import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/loan_application.dart';
import '../widgets/loan_widgets.dart';

/// Loan step 4: what a bank needs to know.
class LoanDetailsScreen extends StatefulWidget {
  const LoanDetailsScreen({super.key});

  @override
  State<LoanDetailsScreen> createState() => _LoanDetailsScreenState();
}

class _LoanDetailsScreenState extends State<LoanDetailsScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _birth = TextEditingController();
  final _id = TextEditingController();
  final _province = TextEditingController();
  final _district = TextEditingController();
  final _commune = TextEditingController();
  final _years = TextEditingController();
  final _income = TextEditingController();
  final _otherLoans = TextEditingController();
  DateTime? _birthDate;
  bool _married = false;

  @override
  void dispose() {
    for (final c in [
      _name, _birth, _id, _province, _district, _commune, _years, _income, _otherLoans, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1990),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 18, now.month, now.day), // adults only
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked == null || !mounted) return;
    _birthDate = picked;
    _birth.text = formatDate(picked);
  }

  void _next() {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    final (:ev, :banks, :papers) = ModalRoute.of(context)!.settings.arguments! as LoanDraft;
    final application = LoanApplication(
      ev: ev,
      banks: {for (final b in banks) b: (status: LenderStatus.pending, needs: null)},
      papers: papers,
      details: LoanDetails(
        fullName: _name.text.trim(),
        birthDate: _birthDate!,
        idNumber: _id.text,
        married: _married,
        province: _province.text.trim(),
        district: _district.text.trim(),
        commune: _commune.text.trim(),
        yearsDriving: int.parse(_years.text),
        incomeCents: int.parse(_income.text) * 100,
        otherLoansCents: int.parse(_otherLoans.text) * 100,
      ),
    );
    AppNavigator.push(AppRoutes.loanEstimate, args: application);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(t.detailsTitle)),
      // Not a ListView: it would drop fields that scroll away, and skip checking them.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StepHeader(4),
              Text(t.aboutYou, style: loanHeading),
              _field(
                t.fullName,
                _name,
                // Family and given name, as on the ID card.
                check: (v) => v.split(RegExp(r'\s+')).length < 2 ? t.errFullName : null,
              ),
              _field(t.birthDate, _birth, onTap: _pickBirthDate),
              _field(
                t.idNumber,
                _id,
                digits: 12,
                check: (v) => v.length < 9 ? t.errIdNumber : null,
              ),
              const SizedBox(height: 14),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(t.single)),
                  ButtonSegment(value: true, label: Text(t.married)),
                ],
                selected: {_married},
                onSelectionChanged: (s) => setState(() => _married = s.first),
              ),
              const SizedBox(height: 28),
              Text(t.address, style: loanHeading),
              _field(t.province, _province),
              _field(t.district, _district),
              _field(t.commune, _commune),
              const SizedBox(height: 28),
              Text(t.workIncome, style: loanHeading),
              _field(t.yearsDriving, _years, digits: 2),
              _field(t.monthlyIncome, _income, digits: 6),
              _field(t.otherLoans, _otherLoans, digits: 6, helper: t.otherLoansHelp),
            ],
          ),
        ),
      ),
      bottomNavigationBar: LoanBottomButton(label: t.next, onPressed: _next),
    );
  }

  /// A required field. [digits] allows only numbers, up to that many. [onTap] makes it a picker.
  Widget _field(
    String label,
    TextEditingController controller, {
    int? digits,
    String? helper,
    String? Function(String)? check,
    VoidCallback? onTap,
  }) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextFormField(
      controller: controller,
      readOnly: onTap != null,
      onTap: onTap,
      keyboardType: digits == null ? TextInputType.text : TextInputType.number,
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      inputFormatters: [
        if (digits != null) ...[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(digits),
        ],
      ],
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        suffixIcon: onTap == null ? null : const Icon(Icons.calendar_today_outlined),
      ),
      validator: (v) {
        final text = (v ?? '').trim();
        return text.isEmpty ? AppLocalizations.of(context)!.errRequired : check?.call(text);
      },
    ),
  );
}
