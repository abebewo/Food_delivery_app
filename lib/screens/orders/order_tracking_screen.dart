import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../widgets/custom_button.dart';
import '../reviews/review_screen.dart';

/// Displays live 6-step order tracking progress, a route preview card,
/// and complete order details (Phase 7).
///
/// Watches [OrderProvider] by [orderId] so status updates reflect immediately.
class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({
    super.key,
    required this.orderId,
  });

  final String orderId;

  Future<void> _advanceDemoStatus(
    BuildContext context,
    OrderProvider orderProvider,
  ) async {
    final next = await orderProvider.advanceOrderStatus(orderId);
    if (!context.mounted || next == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Order status updated to: ${next.label}'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final order = orderProvider.orderById(orderId);
    final textTheme = Theme.of(context).textTheme;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Tracking')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 64,
                  color: AppColors.secondary,
                ),
                const SizedBox(height: AppSizes.md),
                Text('Order not found', style: textTheme.titleLarge),
                const SizedBox(height: AppSizes.lg),
                CustomButton(
                  label: 'Go Back',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentStep = order.orderStatus.stepIndex;
    final totalSteps = OrderStatus.trackingSteps.length;
    final isDelivered = order.orderStatus.isCompleted;
    final isRejected = order.orderStatus.isRejected;
    final progress = isRejected ? 0.0 : (currentStep + 1) / totalSteps;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Order'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.md,
          AppSizes.sm,
          AppSizes.md,
          AppSizes.xl,
        ),
        children: [
          // Status hero card
          Container(
            padding: const EdgeInsets.all(AppSizes.md + 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isRejected
                    ? const [AppColors.error, Color(0xFF8E0000)]
                    : isDelivered
                        ? const [AppColors.accent, Color(0xFF1B5E20)]
                        : const [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppSizes.radiusXl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.orderId,
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  children: [
                    Icon(
                      isRejected
                          ? Icons.cancel_rounded
                          : isDelivered
                              ? Icons.check_circle_rounded
                              : Icons.delivery_dining_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(
                      child: Text(
                        order.orderStatus.label,
                        style: textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  isRejected
                      ? 'Order declined by ${order.restaurantName}'
                      : 'Step ${currentStep + 1} of $totalSteps • ${order.restaurantName}',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                  backgroundColor: Colors.white.withValues(alpha: 0.28),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),

          // Simulated delivery route map card (ready for Google Maps API later)
          _DeliveryMapPreview(order: order),
          const SizedBox(height: AppSizes.lg),

          // 6-step visual progress timeline
          Text('Order Progress', style: textTheme.titleLarge),
          const SizedBox(height: AppSizes.sm),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Column(
                children: [
                  for (int i = 0; i < totalSteps; i++)
                    _TimelineStepTile(
                      status: OrderStatus.trackingSteps[i],
                      isCompleted:
                          !isRejected && (i < currentStep || isDelivered),
                      isCurrent:
                          !isRejected && i == currentStep && !isDelivered,
                      isLast: i == totalSteps - 1,
                    ),
                ],
              ),
            ),
          ),

          // Demo helper so learners can step through tracking without a backend
          if (!AppConfig.useFirebase && !isDelivered && !isRejected) ...[
            const SizedBox(height: AppSizes.md),
            CustomButton(
              label: 'Advance Status (Demo)',
              icon: Icons.fast_forward_rounded,
              isOutlined: true,
              onPressed: () => _advanceDemoStatus(context, orderProvider),
            ),
          ],

          // Delivered orders can be rated and reviewed
          if (isDelivered) ...[
            const SizedBox(height: AppSizes.md),
            CustomButton(
              label: 'Rate & Review Order',
              icon: Icons.rate_review_rounded,
              onPressed: () {
                final restaurant = context
                    .read<RestaurantProvider>()
                    .restaurantById(order.restaurantId);
                if (restaurant == null) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReviewScreen(
                      restaurant: restaurant,
                      initialOrderId: order.orderId,
                    ),
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: AppSizes.lg),

          // Order details card
          Text('Order Details', style: textTheme.titleLarge),
          const SizedBox(height: AppSizes.sm),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailLine(
                    icon: Icons.location_on_outlined,
                    label: 'Delivery address',
                    value: order.deliveryAddress,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  _DetailLine(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: order.customerPhone,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  _DetailLine(
                    icon: Icons.payments_outlined,
                    label: 'Payment',
                    value: '${order.paymentMethod.label} '
                        '(${order.paymentStatus.label})',
                  ),
                  if (order.notes.isNotEmpty) ...[
                    const SizedBox(height: AppSizes.sm),
                    _DetailLine(
                      icon: Icons.notes_rounded,
                      label: 'Notes',
                      value: order.notes,
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                    child: Divider(),
                  ),
                  for (final item in order.foodItems)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Text(
                            '${item.quantity}×',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: AppSizes.sm),
                          Expanded(
                            child: Text(
                              item.foodName,
                              style: textTheme.bodyLarge,
                            ),
                          ),
                          Text(
                            item.formattedLineTotal,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                    child: Divider(),
                  ),
                  _MoneyRow(label: 'Subtotal', value: order.formattedSubtotal),
                  const SizedBox(height: AppSizes.xs),
                  _MoneyRow(
                    label: 'Delivery Fee',
                    value: order.formattedDeliveryFee,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  _MoneyRow(
                    label: 'Total',
                    value: order.formattedTotal,
                    isTotal: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryMapPreview extends StatelessWidget {
  const _DeliveryMapPreview({required this.order});

  final OrderModel order;

  double get _riderProgress {
    switch (order.orderStatus) {
      case OrderStatus.orderPlaced:
      case OrderStatus.orderAccepted:
      case OrderStatus.preparingFood:
        return 0.08;
      case OrderStatus.readyForPickup:
        return 0.25;
      case OrderStatus.outForDelivery:
        return 0.65;
      case OrderStatus.delivered:
        return 1.0;
      case OrderStatus.rejected:
        return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 120,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.lg,
              vertical: AppSizes.md,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFEFE9E1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final travelWidth =
                        (constraints.maxWidth - 40).clamp(0.0, 1000.0);
                    final riderLeft = travelWidth * _riderProgress;

                    return SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          // Track base line
                          Positioned(
                            left: 20,
                            right: 20,
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.border,
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radiusFull),
                              ),
                            ),
                          ),
                          // Active progress line
                          Positioned(
                            left: 20,
                            width: (travelWidth * _riderProgress)
                                .clamp(0.0, travelWidth),
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: order.orderStatus.isCompleted
                                    ? AppColors.accent
                                    : AppColors.primary,
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radiusFull),
                              ),
                            ),
                          ),
                          // Restaurant pin
                          const Positioned(
                            left: 0,
                            child: _MapPin(
                              icon: Icons.storefront_rounded,
                              color: AppColors.secondary,
                            ),
                          ),
                          // Customer home pin
                          const Positioned(
                            right: 0,
                            child: _MapPin(
                              icon: Icons.home_rounded,
                              color: AppColors.accent,
                            ),
                          ),
                          // Animated rider pin
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            left: riderLeft,
                            child: const _MapPin(
                              icon: Icons.delivery_dining_rounded,
                              color: AppColors.primary,
                              elevated: true,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        order.restaurantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Text(
                      'Your Location',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.sm,
            ),
            color: AppColors.surface,
            child: Row(
              children: [
                const Icon(
                  Icons.map_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSizes.xs + 2),
                Expanded(
                  child: Text(
                    'Route preview — connect Google Maps API for live GPS.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.icon,
    required this.color,
    this.elevated = false,
  });

  final IconData icon;
  final Color color;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: 19, color: Colors.white),
    );
  }
}

class _TimelineStepTile extends StatelessWidget {
  const _TimelineStepTile({
    required this.status,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLast,
  });

  final OrderStatus status;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dotColor = isCompleted
        ? AppColors.accent
        : isCurrent
            ? AppColors.primary
            : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: (isCompleted || isCurrent)
                        ? dotColor
                        : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: 2),
                  ),
                  child: isCompleted
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : isCurrent
                          ? const Center(
                              child: SizedBox(
                                width: 8,
                                height: 8,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            )
                          : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      color: isCompleted ? AppColors.accent : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm + 4),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSizes.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      color: (isCompleted || isCurrent)
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: isCurrent
                          ? FontWeight.w700
                          : isCompleted
                              ? FontWeight.w600
                              : FontWeight.w400,
                    ),
                  ),
                  if (isCurrent)
                    Text(
                      'Current status',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.secondary),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          label,
          style: isTotal
              ? textTheme.titleMedium
              : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: isTotal
              ? textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                )
              : textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}
