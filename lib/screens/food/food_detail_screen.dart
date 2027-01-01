import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/food_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/review_provider.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/food_card.dart';
import '../cart/cart_screen.dart';
import '../restaurants/restaurant_detail_screen.dart';
import '../reviews/review_screen.dart';

/// Displays complete details for a single food item (Phase 4).
///
/// Shows image, name, description, price, restaurant name, rating,
/// availability, quantity selector, and an Add to Cart button whose
/// persistent cart wiring arrives in Phase 5.
class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({
    super.key,
    required this.food,
  });

  final FoodModel food;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  int _quantity = 1;

  double get _totalPrice => widget.food.price * _quantity;

  void _decrementQuantity() {
    if (_quantity <= 1) return;
    setState(() => _quantity--);
  }

  void _incrementQuantity() {
    if (_quantity >= 20) return;
    setState(() => _quantity++);
  }

  Future<void> _handleAddToCart() async {
    if (!widget.food.isAvailable) return;

    final restaurantProvider = context.read<RestaurantProvider>();
    final cartProvider = context.read<CartProvider>();
    final restaurant = restaurantProvider.restaurantById(widget.food.restaurantId);

    if (restaurant == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not find restaurant info for this item.'),
          ),
        );
      return;
    }

    var shouldReplace = false;
    if (cartProvider.isFromOtherRestaurant(restaurant.restaurantId)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Start a new cart?'),
            content: Text(
              'Your cart has items from ${cartProvider.restaurantName}. '
              'Replace them with items from ${restaurant.restaurantName}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep Current'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Start New Cart'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
      shouldReplace = true;
    }

    final added = cartProvider.addItem(
      food: widget.food,
      restaurant: restaurant,
      quantity: _quantity,
      replaceExisting: shouldReplace,
    );
    if (!added || !mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added $_quantity × ${widget.food.foodName} to cart.',
          ),
          action: SnackBarAction(
            label: 'View Cart',
            textColor: AppColors.warning,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              );
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantProvider>();
    final reviewProvider = context.watch<ReviewProvider>();
    final quantityInCart = context.watch<CartProvider>().quantityOf(
          widget.food.foodId,
        );
    final restaurant = provider.restaurantById(widget.food.restaurantId);
    final categoryName = provider.categoryNameById(widget.food.categoryId);
    final foodReviews = reviewProvider.reviewsForFood(widget.food.foodId);
    final foodRating = reviewProvider.averageRatingForFood(
      widget.food.foodId,
      fallback: widget.food.rating,
    );
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textOnPrimary,
            leading: Padding(
              padding: const EdgeInsets.all(AppSizes.sm),
              child: Material(
                color: AppColors.surface.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.secondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            actions: const [
              Padding(
                padding: EdgeInsets.all(AppSizes.sm),
                child: CartIconButton(outlined: true),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: FoodImageBanner(
                food: widget.food,
                height: 240,
                iconSize: 64,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSizes.md),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Badges row: Category + Availability
                Wrap(
                  spacing: AppSizes.sm,
                  runSpacing: AppSizes.sm,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm + 4,
                        vertical: AppSizes.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusFull),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        categoryName,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm + 4,
                        vertical: AppSizes.xs,
                      ),
                      decoration: BoxDecoration(
                        color: widget.food.isAvailable
                            ? AppColors.accent.withValues(alpha: 0.14)
                            : AppColors.error.withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusFull),
                      ),
                      child: Text(
                        widget.food.isAvailable
                            ? 'Available'
                            : 'Currently Unavailable',
                        style: textTheme.labelSmall?.copyWith(
                          color: widget.food.isAvailable
                              ? AppColors.accent
                              : AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.sm + 4),

                // Food name + price
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.food.foodName,
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Text(
                      widget.food.formattedPrice,
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),

                // Rating + Restaurant link
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      foodRating.toStringAsFixed(1),
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    if (restaurant != null) ...[
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.xs + 2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReviewScreen(
                                restaurant: restaurant,
                                food: widget.food,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          foodReviews.isEmpty
                              ? '(Reviews)'
                              : '(${foodReviews.length})',
                        ),
                      ),
                    ],
                    const SizedBox(width: AppSizes.md),
                    const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.secondary,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: InkWell(
                        onTap: restaurant == null
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => RestaurantDetailScreen(
                                      restaurant: restaurant,
                                    ),
                                  ),
                                );
                              },
                        child: Text(
                          restaurant?.restaurantName ?? 'FoodExpress Partner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: restaurant == null
                                ? AppColors.textSecondary
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                            decoration: restaurant == null
                                ? TextDecoration.none
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),

                // Description
                Text('Description', style: textTheme.titleLarge),
                const SizedBox(height: AppSizes.sm),
                Text(
                  widget.food.description.isNotEmpty
                      ? widget.food.description
                      : 'Freshly prepared with quality ingredients.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: AppSizes.lg),

                // Quantity selector card
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Quantity', style: textTheme.titleMedium),
                            Text(
                              'Subtotal: \$${_totalPrice.toStringAsFixed(2)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (quantityInCart > 0)
                              Text(
                                '$quantityInCart already in cart',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        _QuantityStepButton(
                          icon: Icons.remove_rounded,
                          tooltip: 'Decrease quantity',
                          onPressed: widget.food.isAvailable && _quantity > 1
                              ? _decrementQuantity
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.md,
                          ),
                          child: Text(
                            '$_quantity',
                            style: textTheme.titleLarge,
                          ),
                        ),
                        _QuantityStepButton(
                          icon: Icons.add_rounded,
                          tooltip: 'Increase quantity',
                          onPressed: widget.food.isAvailable && _quantity < 20
                              ? _incrementQuantity
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.xl),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.md,
            AppSizes.sm + 4,
            AppSizes.md,
            AppSizes.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: CustomButton(
            label: widget.food.isAvailable
                ? 'Add to Cart • \$${_totalPrice.toStringAsFixed(2)}'
                : 'Currently Unavailable',
            icon: widget.food.isAvailable
                ? Icons.add_shopping_cart_rounded
                : Icons.block_rounded,
            onPressed: widget.food.isAvailable ? _handleAddToCart : null,
          ),
        ),
      ),
    );
  }
}

class _QuantityStepButton extends StatelessWidget {
  const _QuantityStepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Material(
      color: enabled ? AppColors.primary : AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: enabled ? AppColors.textOnPrimary : AppColors.textSecondary,
        ),
      ),
    );
  }
}
