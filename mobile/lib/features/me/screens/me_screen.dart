import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) => Center(child: Text(AppLocalizations.of(context)!.tabMe));
}
