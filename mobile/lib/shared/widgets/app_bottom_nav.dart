import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});
  final AppTab current;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Material(
      color: Colors.white,
      shape: const Border(top: BorderSide(color: AppColors.line)),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final tab in AppTab.values)
              Expanded(
                child: switch (tab) {
                  AppTab.tasks => _item(tab, Icons.format_list_bulleted, t.tabTasks),
                  AppTab.charge => _item(tab, Icons.bolt_outlined, t.tabCharge),
                  AppTab.loan => _item(tab, Icons.description_outlined, t.tabLoan),
                  AppTab.me => _item(tab, Icons.person_outline, t.tabMe),
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _item(AppTab tab, IconData icon, String label) {
    final on = tab == current;
    final color = on ? AppColors.greenDark : AppColors.muted;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: () => AppNavigator.goTab(tab),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: on ? AppColors.greenBright : null,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
              ),
            ),
            const SizedBox(height: 7),
            Icon(icon, size: 24, color: color),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
