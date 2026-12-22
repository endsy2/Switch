import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/loan_application.dart';
import '../widgets/loan_widgets.dart';

// SAMPLE times. The bank decides these once the API has meetings.
const _times = [
  TimeOfDay(hour: 9, minute: 0),
  TimeOfDay(hour: 10, minute: 30),
  TimeOfDay(hour: 14, minute: 0),
  TimeOfDay(hour: 15, minute: 30),
];

/// Accepting an offer: pick a branch, day and time. Opened with the [Bank] that made the offer.
class LoanVisitScreen extends StatefulWidget {
  const LoanVisitScreen({super.key});

  @override
  State<LoanVisitScreen> createState() => _LoanVisitScreenState();
}

class _LoanVisitScreenState extends State<LoanVisitScreen> {
  late final List<DateTime> _days = () {
    final now = DateTime.now();
    return [for (var i = 1; i <= 7; i++) DateTime(now.year, now.month, now.day + i)]
        .where((d) => d.weekday <= DateTime.friday)
        .toList();
  }();
  String? _branch;
  DateTime? _day;
  TimeOfDay? _time;

  void _confirm(Bank bank) {
    final (day, time) = (_day!, _time!);
    currentApplication.value = currentApplication.value?.copyWith(
      visit: (
        bank: bank,
        branch: _branch!,
        at: DateTime(day.year, day.month, day.day, time.hour, time.minute),
      ),
    );
    AppNavigator.goTab(AppTab.loan);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final bank = ModalRoute.of(context)!.settings.arguments! as Bank;
    final dates = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.visitTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(bank.name, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
          const SizedBox(height: 16),
          _choices(t.branch, bank.branches, _branch, (b) => b, (b) => _branch = b),
          _choices(t.day, _days, _day, dates.formatMediumDate, (d) => _day = d),
          _choices(t.time, _times, _time, (x) => x.format(context), (x) => _time = x),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: t.confirmVisit,
        onPressed: _branch == null || _day == null || _time == null ? null : () => _confirm(bank),
      ),
    );
  }

  Widget _choices<T>(
    String title,
    List<T> options,
    T? picked,
    String Function(T) label,
    void Function(T) pick,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: loanHeading),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final o in options)
              ChoiceChip(
                label: Text(label(o)),
                selected: o == picked,
                onSelected: (_) => setState(() => pick(o)),
              ),
          ],
        ),
      ],
    ),
  );
}
