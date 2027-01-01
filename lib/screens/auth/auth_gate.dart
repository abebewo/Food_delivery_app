import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/auth_navigation.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../admin/admin_dashboard_screen.dart';
import '../delivery/delivery_dashboard_screen.dart';
import '../home/home_shell.dart';
import 'welcome_screen.dart';

/// Chooses the first screen based on authentication status.
///
/// Think of this as a traffic controller:
/// - still checking session → loading spinner
/// - signed in → HomeShell
/// - signed out → WelcomeScreen
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthStatus? _previousStatus;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // When the user just signed in, clear Login/Register routes that may
    // still be sitting on top of this gate.
    if (_previousStatus != auth.status) {
      final wasAuthenticated = _previousStatus == AuthStatus.authenticated;
      final isAuthenticated = auth.status == AuthStatus.authenticated;
      _previousStatus = auth.status;

      if (!wasAuthenticated && isAuthenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          clearAuthStack(context);
        });
      }
    }

    switch (auth.status) {
      case AuthStatus.unknown:
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        );
      case AuthStatus.authenticated:
        final role = auth.user?.role ?? UserRole.customer;
        switch (role) {
          case UserRole.restaurantAdmin:
            return const AdminDashboardScreen();
          case UserRole.deliveryPerson:
            return const DeliveryDashboardScreen();
          case UserRole.customer:
            return const HomeShell();
        }
      case AuthStatus.unauthenticated:
        return const WelcomeScreen();
    }
  }
}
