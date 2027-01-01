import 'package:material_ui/material_ui.dart';

/// Clears Login / Register / Forgot Password routes so AuthGate's Home
/// (or Welcome) screen becomes visible again.
///
/// Why this is needed:
/// Auth screens are opened with `Navigator.push`, so they sit *on top* of
/// AuthGate. When login succeeds, AuthGate rebuilds to Home underneath —
/// but without popping, you would still see the Login screen and think
/// nothing happened.
void clearAuthStack(BuildContext context) {
  final navigator = Navigator.of(context);
  if (!navigator.canPop()) return;
  navigator.popUntil((route) => route.isFirst);
}
