import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/loan_application.dart';
import '../widgets/loan_tracker.dart';
import '../widgets/loan_widgets.dart';

/// Loan tab: what it is and how it works, or the tracker once the driver has applied.
/// No amounts on the start page: the driver has not picked an EV yet.
class LoanScreen extends StatelessWidget {
  const LoanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Colors.white,
        child: Stack(
          children: [
            ValueListenableBuilder(
              valueListenable: currentApplication,
              builder: (context, sent, _) =>
                  sent == null ? _start(context, t) : LoanTracker(application: sent),
            ),
            // Keeps the status bar readable while the list scrolls under it.
            Container(height: MediaQuery.paddingOf(context).top, color: AppColors.forest),
          ],
        ),
      ),
    );
  }

  Widget _start(BuildContext context, AppLocalizations t) => ListView(
    padding: EdgeInsets.zero,
    children: [
      _header(context, t),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.howItWorks, style: loanHeading),
            const SizedBox(height: 8),
            for (final (i, text) in [t.loanStep1, t.loanStep2, t.loanStep3, t.loanStep4].indexed)
              LoanStep(number: i + 1, text: text),
          ],
        ),
      ),
    ],
  );

  Widget _header(BuildContext context, AppLocalizations t) => Container(
    decoration: const BoxDecoration(
      color: AppColors.forest,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.loanTitle,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(t.loanIntro, style: const TextStyle(fontSize: 16, color: Color(0xFFBFE0CF))),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: () => AppNavigator.push(AppRoutes.loanChooseEv),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.forest,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: Text(t.loanApply, style: buttonText),
        ),
      ],
    ),
  );
}
