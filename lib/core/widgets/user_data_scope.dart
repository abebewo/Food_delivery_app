import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_config.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/delivery_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/review_provider.dart';

/// Loads and clears user-specific data when the signed-in user changes.
///
/// Public catalog and cart data load at startup. Orders, reviews, and
/// deliveries load only after [AuthProvider] confirms a user. On logout or
/// account switch, old data is cleared and stale loads are ignored.
class UserDataScope extends StatefulWidget {
  const UserDataScope({super.key, required this.child});

  final Widget child;

  @override
  State<UserDataScope> createState() => _UserDataScopeState();
}

class _UserDataScopeState extends State<UserDataScope> {
  String? _sessionKey;
  int _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    _syncSession(auth);
  }

  void _syncSession(AuthProvider auth) {
    final user = auth.status == AuthStatus.authenticated ? auth.user : null;
    final key = user == null ? null : '${user.userId}|${user.role.name}';
    if (key == _sessionKey) return;

    _sessionKey = key;
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _generation) return;
      if (user == null) {
        _clearUserData();
      } else {
        _loadUserData(user);
      }
    });
  }

  void _clearUserData() {
    context.read<OrderProvider>().clear();
    context.read<ReviewProvider>().clear();
    context.read<DeliveryProvider>().clear();
  }

  void _loadUserData(UserModel user) {
    // Clear old data first so another account's data never stays visible.
    _clearUserData();

    final orderProvider = context.read<OrderProvider>();
    final reviewProvider = context.read<ReviewProvider>();
    final deliveryProvider = context.read<DeliveryProvider>();

    if (AppConfig.useFirebase) {
      reviewProvider.startRealtime();
      switch (user.role) {
        case UserRole.customer:
          orderProvider.startRealtimeForCustomer(user.userId);
        case UserRole.restaurantAdmin:
          orderProvider.startRealtimeForAdmin();
          deliveryProvider.startRealtimeForAdmin();
        case UserRole.deliveryPerson:
          orderProvider.startRealtimeForDeliveryPerson(user.userId);
          deliveryProvider.startRealtimeForDeliveryPerson(user.userId);
      }
      return;
    }

    reviewProvider.loadReviews();
    switch (user.role) {
      case UserRole.customer:
        orderProvider.loadOrders(customerId: user.userId);
      case UserRole.restaurantAdmin:
        orderProvider.loadOrdersForAdmin();
        deliveryProvider.loadAllDeliveries();
      case UserRole.deliveryPerson:
        orderProvider.loadOrdersForDeliveryPerson(user.userId);
        deliveryProvider.loadDeliveriesForPerson(user.userId);
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
