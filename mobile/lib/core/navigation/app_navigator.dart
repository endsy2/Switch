import 'package:flutter/widgets.dart';

/// Bottom tabs, in display order.
enum AppTab { tasks, charge, loan, me }

/// Route names. Register each screen in the `routes` map in `main.dart`.
abstract final class AppRoutes {
  static const home = '/';
  static const loanChooseEv = '/loan/choose-ev';
  static const loanDetails = '/loan/details';
  static const loanEstimate = '/loan/estimate';
  static const loanVisit = '/loan/visit';
  static const loanBanks = '/loan/banks';
  static const loanBankInfo = '/loan/bank-info';
  static const loanPapers = '/loan/papers';
}

/// The one way to navigate. Needs no BuildContext, and lets a feature open
/// another feature's screen without importing it.
abstract final class AppNavigator {
  static final key = GlobalKey<NavigatorState>();
  static final tab = ValueNotifier(AppTab.tasks);

  /// Closes any pushed screens and shows [t].
  static void goTab(AppTab t) {
    key.currentState?.popUntil((r) => r.isFirst);
    tab.value = t;
  }

  /// Read [args] in the screen with `ModalRoute.of(context)!.settings.arguments`.
  static Future<Object?> push(String route, {Object? args}) =>
      key.currentState!.pushNamed(route, arguments: args);

  static void pop([Object? result]) => key.currentState!.pop(result);
}
