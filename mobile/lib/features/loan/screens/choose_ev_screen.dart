import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../l10n/app_localizations.dart';
import '../data/ev.dart';
import '../widgets/loan_widgets.dart';

/// Loan step 1: pick one EV. Next stays off until something is picked.
class ChooseEvScreen extends StatefulWidget {
  const ChooseEvScreen({super.key});

  @override
  State<ChooseEvScreen> createState() => _ChooseEvScreenState();
}

class _ChooseEvScreenState extends State<ChooseEvScreen> {
  Ev? _picked;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(t.chooseEv)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepHeader(1),
          for (final ev in sampleEvs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: EvCard(
                ev: ev,
                selected: ev == _picked,
                onTap: () => setState(() => _picked = ev),
              ),
            ),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: t.next,
        onPressed: _picked == null
            ? null
            : () => AppNavigator.push(AppRoutes.loanBanks, args: _picked),
      ),
    );
  }
}
