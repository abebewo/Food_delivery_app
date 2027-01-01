import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/delivery_model.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/delivery_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/custom_button.dart';
import '../profile/profile_screen.dart';

/// Role-guarded dashboard for Delivery Personnel (Phase 9).
///
/// Tabs:
/// 1. Available — orders marked "Ready for Pickup" waiting for a driver
/// 2. My Deliveries — accept, update location, start delivery, mark delivered
class DeliveryDashboardScreen extends StatelessWidget {
  const DeliveryDashboardScreen({super.key});

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfileScreen(showBackButton: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null || user.role != UserRole.deliveryPerson) {
      return Scaffold(
        appBar: AppBar(title: const Text('Delivery Dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 64,
                  color: AppColors.error,
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  'Access Denied',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Only Delivery Person accounts can access this dashboard.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSizes.lg),
                CustomButton(
                  label: 'Go Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Delivery Dashboard'),
          actions: [
            IconButton(
              tooltip: 'Profile',
              onPressed: () => _openProfile(context),
              icon: const Icon(Icons.person_outline_rounded),
            ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Available'),
              Tab(text: 'My Deliveries'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AvailableDeliveriesTab(deliveryPersonId: user.userId),
            _AssignedDeliveriesTab(deliveryPersonId: user.userId),
          ],
        ),
      ),
    );
  }
}

class _AvailableDeliveriesTab extends StatelessWidget {
  const _AvailableDeliveriesTab({required this.deliveryPersonId});

  final String deliveryPersonId;

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final deliveryProvider = context.watch<DeliveryProvider>();
    final readyOrders = orderProvider.readyForDeliveryOrders
        .where((order) => deliveryProvider.deliveryForOrder(order.orderId) == null)
        .toList();
    final textTheme = Theme.of(context).textTheme;

    if (readyOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delivery_dining_outlined,
                size: 56,
                color: AppColors.secondary,
              ),
              const SizedBox(height: AppSizes.md),
              Text('No deliveries waiting', style: textTheme.titleLarge),
              const SizedBox(height: AppSizes.xs),
              Text(
                'Orders marked "Ready for Pickup" by restaurants will appear here.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSizes.md),
      itemCount: readyOrders.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm + 4),
      itemBuilder: (context, index) {
        final order = readyOrders[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.restaurantName, style: textTheme.titleMedium),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Order ${order.orderId} • ${order.formattedTotal}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        order.deliveryAddress,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                CustomButton(
                  label: 'Accept Delivery',
                  icon: Icons.check_rounded,
                  onPressed: () async {
                    await deliveryProvider.acceptAssignment(
                      orderId: order.orderId,
                      deliveryPersonId: deliveryPersonId,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Accepted delivery for ${order.orderId}.',
                          ),
                        ),
                      );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AssignedDeliveriesTab extends StatelessWidget {
  const _AssignedDeliveriesTab({required this.deliveryPersonId});

  final String deliveryPersonId;

  Future<void> _updateLocationDialog(
    BuildContext context,
    DeliveryModel delivery,
  ) async {
    final controller = TextEditingController(text: delivery.currentLocation);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Delivery Location'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Current location note',
              hintText: 'e.g. Passing Bole Road intersection',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                await context.read<DeliveryProvider>().updateDelivery(
                      deliveryId: delivery.deliveryId,
                      currentLocation: controller.text.trim(),
                    );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deliveryProvider = context.watch<DeliveryProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final assigned = deliveryProvider.deliveriesForPerson(deliveryPersonId);
    final textTheme = Theme.of(context).textTheme;

    if (assigned.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.assignment_outlined,
                size: 56,
                color: AppColors.secondary,
              ),
              const SizedBox(height: AppSizes.md),
              Text('No assigned deliveries', style: textTheme.titleLarge),
              const SizedBox(height: AppSizes.xs),
              Text(
                'Accept a ready order from the Available tab to start.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSizes.md),
      itemCount: assigned.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm + 4),
      itemBuilder: (context, index) {
        final delivery = assigned[index];
        final order = orderProvider.orderById(delivery.orderId);
        final isDelivered = delivery.deliveryStatus == DeliveryStatus.delivered;

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order?.orderId ?? delivery.orderId,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm + 2,
                        vertical: AppSizes.xs,
                      ),
                      decoration: BoxDecoration(
                        color: (isDelivered ? AppColors.accent : AppColors.primary)
                            .withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusFull),
                      ),
                      child: Text(
                        delivery.deliveryStatus.label,
                        style: textTheme.labelSmall?.copyWith(
                          color: isDelivered
                              ? AppColors.accent
                              : AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.xs),
                if (order != null) ...[
                  Text(
                    'Customer: ${order.customerName} (${order.customerPhone})',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Deliver to: ${order.deliveryAddress}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Current location: ${delivery.currentLocation}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!isDelivered) ...[
                  const SizedBox(height: AppSizes.md),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          label: 'Update Location',
                          isOutlined: true,
                          onPressed: () =>
                              _updateLocationDialog(context, delivery),
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      Expanded(
                        child: delivery.deliveryStatus != DeliveryStatus.onTheWay
                            ? CustomButton(
                                label: 'Start Delivery',
                                onPressed: () async {
                                  await deliveryProvider.updateDelivery(
                                    deliveryId: delivery.deliveryId,
                                    status: DeliveryStatus.onTheWay,
                                    currentLocation: 'On the way to customer',
                                  );
                                  await orderProvider.updateOrderStatus(
                                    delivery.orderId,
                                    OrderStatus.outForDelivery,
                                  );
                                },
                              )
                            : CustomButton(
                                label: 'Mark Delivered',
                                onPressed: () async {
                                  await deliveryProvider.updateDelivery(
                                    deliveryId: delivery.deliveryId,
                                    status: DeliveryStatus.delivered,
                                    currentLocation: 'Delivered to customer',
                                  );
                                  await orderProvider.updateOrderStatus(
                                    delivery.orderId,
                                    OrderStatus.delivered,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
