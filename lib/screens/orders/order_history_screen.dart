import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/custom_button.dart';
import 'order_tracking_screen.dart';

/// Displays customer orders separated into Active and Previous tabs (Phase 7).
class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({
    super.key,
    required this.onBrowseRestaurants,
  });

  final VoidCallback onBrowseRestaurants;

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${months[date.month - 1]} ${date.day}, ${date.year} • $hour:$minute';
  }

  void _openTracking(BuildContext context, OrderModel order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderTrackingScreen(orderId: order.orderId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final customerId = auth.user?.userId ?? 'guest_demo';
    final activeOrders = orderProvider.activeOrdersForCustomer(customerId);
    final pastOrders = orderProvider.pastOrdersForCustomer(customerId);
    final textTheme = Theme.of(context).textTheme;

    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.md,
                AppSizes.md,
                AppSizes.md,
                AppSizes.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Orders', style: textTheme.headlineMedium),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Track live deliveries and review past meals.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Active'),
                Tab(text: 'Previous'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _OrderListTab(
                    orders: activeOrders,
                    emptyTitle: 'No active orders',
                    emptyMessage:
                        'When you place an order, you can track every step right here.',
                    onRefresh: () =>
                        orderProvider.loadOrders(customerId: customerId),
                    onBrowseRestaurants: onBrowseRestaurants,
                    onOrderTap: (order) => _openTracking(context, order),
                    formatDate: _formatDate,
                  ),
                  _OrderListTab(
                    orders: pastOrders,
                    emptyTitle: 'No previous orders yet',
                    emptyMessage:
                        'Delivered orders will appear here for easy review.',
                    onRefresh: () =>
                        orderProvider.loadOrders(customerId: customerId),
                    onBrowseRestaurants: onBrowseRestaurants,
                    onOrderTap: (order) => _openTracking(context, order),
                    formatDate: _formatDate,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderListTab extends StatelessWidget {
  const _OrderListTab({
    required this.orders,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onRefresh,
    required this.onBrowseRestaurants,
    required this.onOrderTap,
    required this.formatDate,
  });

  final List<OrderModel> orders;
  final String emptyTitle;
  final String emptyMessage;
  final Future<void> Function() onRefresh;
  final VoidCallback onBrowseRestaurants;
  final ValueChanged<OrderModel> onOrderTap;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 40,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                emptyTitle,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppSizes.xs),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSizes.lg),
              CustomButton(
                label: 'Browse Restaurants',
                icon: Icons.storefront_rounded,
                onPressed: onBrowseRestaurants,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.md),
        itemCount: orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.md - 2),
        itemBuilder: (context, index) {
          final order = orders[index];
          return _OrderSummaryCard(
            order: order,
            dateLabel: formatDate(order.createdAt),
            onTap: () => onOrderTap(order),
          );
        },
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.order,
    required this.dateLabel,
    required this.onTap,
  });

  final OrderModel order;
  final String dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDone = order.orderStatus.isCompleted;
    final isRejected = order.orderStatus.isRejected;
    final badgeColor = isRejected
        ? AppColors.error
        : isDone
            ? AppColors.accent
            : AppColors.primary;
    final progressValue = isRejected
        ? 0.0
        : (order.orderStatus.stepIndex + 1) / OrderStatus.trackingSteps.length;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm + 2,
                      vertical: AppSizes.xs,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    ),
                    child: Text(
                      order.orderStatus.label,
                      style: textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.xs),
              Text(
                '${order.orderId} • $dateLabel',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                child: Divider(),
              ),
              Row(
                children: [
                  Text(
                    '${order.totalItemCount} '
                    '${order.totalItemCount == 1 ? 'item' : 'items'}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Text(
                    '• ${order.paymentMethod.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    order.formattedTotal,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.sm),
              LinearProgressIndicator(
                value: progressValue,
                minHeight: 6,
                borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                backgroundColor: AppColors.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
