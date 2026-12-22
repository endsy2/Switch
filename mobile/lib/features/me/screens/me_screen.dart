import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_locale.dart';
import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/driver.dart';
import '../widgets/me_widgets.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.comingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              const ProfileHeader(driver: sampleDriver),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RowGroup(
                      children: [
                        MenuRow(
                          icon: Icons.account_balance_outlined,
                          label: t.myLoan,
                          onTap: () => AppNavigator.goTab(AppTab.loan),
                        ),
                        MenuRow(
                          icon: Icons.shield_outlined,
                          label: t.insurance,
                          onTap: () => _comingSoon(context),
                        ),
                        MenuRow(
                          icon: Icons.help_outline,
                          label: t.help,
                          onTap: () => _comingSoon(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      t.settings,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    RowGroup(children: [_language(context, t)]),
                  ],
                ),
              ),
            ],
          ),
          // Keeps the status bar readable while the list scrolls under it.
          Container(height: MediaQuery.paddingOf(context).top, color: AppColors.forest),
        ],
      ),
    );
  }

  Widget _language(BuildContext context, AppLocalizations t) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t.language, style: const TextStyle(fontSize: 16, color: AppColors.ink)),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'km', label: Text('ខ្មែរ')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {Localizations.localeOf(context).languageCode},
          onSelectionChanged: (s) => appLocale.value = Locale(s.first),
        ),
      ],
    ),
  );
}
