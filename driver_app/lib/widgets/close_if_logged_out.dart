import 'package:material_ui/material_ui.dart';

import '../session.dart';

/// Call this after using the backend from a page that covers the tabs. If the
/// login no longer works, it closes the page to show the login screen.
bool closeIfLoggedOut(BuildContext context, Session session) {
  if (session.status == .loggedIn) return false;
  Navigator.of(context).popUntil((route) => route.isFirst);
  return true;
}
