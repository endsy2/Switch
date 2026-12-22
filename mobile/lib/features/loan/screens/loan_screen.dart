import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

class LoanScreen extends StatelessWidget {
  const LoanScreen({super.key});

  @override
  Widget build(BuildContext context) => Center(child: Text(AppLocalizations.of(context)!.tabLoan));
}
