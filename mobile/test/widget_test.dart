import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:switch_driver/main.dart';

void main() {
  testWidgets('4 tabs render in English and switch', (tester) async {
    await tester.pumpWidget(const SwitchApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    for (final l in ['Tasks', 'Charge', 'Loan', 'Me']) {
      expect(find.text(l), findsWidgets);
    }
    await tester.tap(find.byIcon(Icons.account_balance));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Khmer is the default locale', (tester) async {
    await tester.pumpWidget(const SwitchApp());
    await tester.pumpAndSettle();
    expect(find.text('កម្ចី'), findsWidgets);
  });
}
