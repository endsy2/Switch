import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../widgets/loan_widgets.dart';

/// The papers one bank needs. Closes with true to choose the bank, false to remove it.
/// No amounts here: they come after the details form, when the driver's earnings are known.
class BankInfoScreen extends StatelessWidget {
  const BankInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final (:bank, :picked) =
        ModalRoute.of(context)!.settings.arguments! as ({Bank bank, bool picked});
    return Scaffold(
      appBar: AppBar(title: Text(bank.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(t.docsNeeded, style: loanHeading),
          const SizedBox(height: 8),
          for (final doc in bank.docs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined, size: 22, color: AppColors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      doc.label(t),
                      style: const TextStyle(fontSize: 16, color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: picked ? t.removeBank : t.chooseBank,
        onPressed: () => AppNavigator.pop(!picked),
      ),
    );
  }
}
