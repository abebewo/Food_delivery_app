import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/cart_item_model.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/food_card.dart';
import '../checkout/checkout_screen.dart';

/// Displays the customer's shopping cart (Phase 5).
///
/// Features:
/// - Increase / decrease item quantities
/// - Remove individual items with Undo
/// - Clear cart with confirmation dialog
/// - Automatic subtotal, delivery fee, and total calculation
/// - Empty-state protection so customers cannot check out with an empty cart
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _confirmClearCart(
    BuildContext context,
    CartProvider cart,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear cart?'),
          content: const Text(
            'Remove all items from your shopping cart? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Clear Cart'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      cart.clearCart();
    }
  }

  void _removeItemWithUndo(
    BuildContext context,
    CartProvider cart,
    CartItemModel item,
  ) {
    final previousRestaurantId = cart.restaurantId;
    final previousRestaurantName = cart.restaurantName;
    final previousDeliveryFee = cart.deliveryFee;

    final removed = cart.removeItem(item.food.foodId);
    if (removed == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${removed.food.foodName} from cart.'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: AppColors.warning,
            onPressed: () {
              cart.restoreItem(
                item: removed,
                restaurantId: previousRestaurantId,
                restaurantName: previousRestaurantName,
                deliveryFee: previousDeliveryFee,
              );
            },
          ),
        ),
      );
  }

  void _proceedToCheckout(BuildContext context, CartProvider cart) {
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Add at least one item before checking out.'),
          ),
        );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CheckoutScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => _confirmClearCart(context, cart),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusFull),
                      ),
                      child: const Icon(
                        Icons.shopping_cart_outlined,
                        size: 42,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    Text(
                      'Your cart is empty',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      'Explore restaurants and add your favorite meals to get started.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSizes.lg),
                    CustomButton(
                      label: 'Browse Food',
                      icon: Icons.restaurant_menu_rounded,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.md,
                AppSizes.sm,
                AppSizes.md,
                AppSizes.lg,
              ),
              children: [
                // Restaurant info banner
                Container(
                  padding: const EdgeInsets.all(AppSizes.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusMd),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm + 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ordering from',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              cart.restaurantName ?? 'Selected Restaurant',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${cart.totalItemCount} '
                        '${cart.totalItemCount == 1 ? 'item' : 'items'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.md),

                // Cart items list
                for (int i = 0; i < cart.items.length; i++) ...[
                  _CartItemCard(
                    item: cart.items[i],
                    onIncrement: () =>
                        cart.incrementQuantity(cart.items[i].food.foodId),
                    onDecrement: () =>
                        cart.decrementQuantity(cart.items[i].food.foodId),
                    onRemove: () =>
                        _removeItemWithUndo(context, cart, cart.items[i]),
                  ),
                  if (i != cart.items.length - 1)
                    const SizedBox(height: AppSizes.sm + 4),
                ],
                const SizedBox(height: AppSizes.lg),

                // Order summary card
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order Summary', style: textTheme.titleLarge),
                        const SizedBox(height: AppSizes.md),
                        _SummaryRow(
                          label: 'Subtotal',
                          value: cart.formattedSubtotal,
                        ),
                        const SizedBox(height: AppSizes.sm),
                        _SummaryRow(
                          label: 'Delivery Fee',
                          value: cart.formattedDeliveryFee,
                          valueColor: cart.deliveryFee <= 0
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                          child: Divider(),
                        ),
                        _SummaryRow(
                          label: 'Total',
                          value: cart.formattedTotal,
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.md,
                  AppSizes.sm + 4,
                  AppSizes.md,
                  AppSizes.md,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: const Border(
                    top: BorderSide(color: AppColors.border),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: CustomButton(
                  label: 'Proceed to Checkout • ${cart.formattedTotal}',
                  icon: Icons.shopping_bag_outlined,
                  onPressed: () => _proceedToCheckout(context, cart),
                ),
              ),
            ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItemModel item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.sm + 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: FoodImageBanner(
                food: item.food,
                width: 78,
                height: 78,
                iconSize: 26,
              ),
            ),
            const SizedBox(width: AppSizes.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.food.foodName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Remove item',
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${item.food.formattedPrice} each',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Row(
                    children: [
                      Text(
                        item.formattedLineTotal,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusMd),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Decrease quantity',
                              onPressed: onDecrement,
                              icon: Icon(
                                item.quantity <= 1
                                    ? Icons.delete_outline_rounded
                                    : Icons.remove_rounded,
                                size: 18,
                                color: item.quantity <= 1
                                    ? AppColors.error
                                    : AppColors.secondary,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '${item.quantity}',
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Increase quantity',
                              onPressed: onIncrement,
                              icon: const Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          label,
          style: isTotal
              ? textTheme.titleLarge
              : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: isTotal
              ? textTheme.titleLarge?.copyWith(color: AppColors.primary)
              : textTheme.bodyLarge?.copyWith(
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}
