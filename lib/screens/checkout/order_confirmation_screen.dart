import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/order_model.dart';
import '../../widgets/custom_button.dart';
import '../orders/order_tracking_screen.dart';

/// Confirmation screen shown right after an order is placed (Phase 6).
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
  });

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      size: 62,
                      color: AppColors.accent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Text(
                  'Order Confirmed!',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Your order from ${order.restaurantName} has been placed '
                  'and is waiting for confirmation.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: AppSizes.lg),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Column(
                      children: [
                        _DetailRow(label: 'Order ID', value: order.orderId),
                        const Divider(height: AppSizes.lg),
                        _DetailRow(
                          label: 'Status',
                          value: order.orderStatus.label,
                          valueColor: AppColors.primary,
                        ),
                        const SizedBox(height: AppSizes.sm),
                        _DetailRow(
                          label: 'Payment',
                          value: '${order.paymentMethod.label} '
                              '(${order.paymentStatus.label})',
                          valueColor: order.paymentStatus == PaymentStatus.paid
                              ? AppColors.accent
                              : AppColors.secondary,
                        ),
                        const SizedBox(height: AppSizes.sm),
                        _DetailRow(
                          label: 'Items',
                          value: '${order.totalItemCount} '
                              '${order.totalItemCount == 1 ? 'item' : 'items'}',
                        ),
                        const SizedBox(height: AppSizes.sm),
                        _DetailRow(
                          label: 'Deliver to',
                          value: order.deliveryAddress,
                        ),
                        const Divider(height: AppSizes.lg),
                        _DetailRow(
                          label: 'Total Paid / Due',
                          value: order.formattedTotal,
                          valueColor: AppColors.primary,
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.lg,
            AppSizes.sm,
            AppSizes.lg,
            AppSizes.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomButton(
                label: 'Track Order',
                icon: Icons.delivery_dining_rounded,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          OrderTrackingScreen(orderId: order.orderId),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSizes.sm),
              CustomButton(
                label: 'Back to Home',
                isOutlined: true,
                icon: Icons.home_rounded,
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: (bold ? textTheme.titleMedium : textTheme.bodyMedium)
                ?.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
