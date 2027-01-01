import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/food_model.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/review_provider.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/food_card.dart';
import '../../widgets/restaurant_card.dart';
import '../food/food_detail_screen.dart';
import '../reviews/review_screen.dart';

/// Shows full details and the live menu for a selected restaurant.
class RestaurantDetailScreen extends StatefulWidget {
  const RestaurantDetailScreen({
    super.key,
    required this.restaurant,
  });

  final RestaurantModel restaurant;

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  String? _selectedCategoryId; // null = All menu items

  Future<void> _toggleFavorite() async {
    final added = await context
        .read<AuthProvider>()
        .toggleFavoriteRestaurant(widget.restaurant.restaurantId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added
                ? 'Saved ${widget.restaurant.restaurantName} to Favorites.'
                : 'Removed ${widget.restaurant.restaurantName} from Favorites.',
          ),
        ),
      );
  }

  void _openFoodDetail(FoodModel food) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailScreen(food: food),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;
    final isFavorite =
        context.watch<AuthProvider>().isFavorite(restaurant.restaurantId);
    final provider = context.watch<RestaurantProvider>();
    final reviewProvider = context.watch<ReviewProvider>();
    final restaurantReviews =
        reviewProvider.reviewsForRestaurant(restaurant.restaurantId);
    final displayRating = reviewProvider.averageRatingForRestaurant(
      restaurant.restaurantId,
      fallback: restaurant.rating,
    );
    final allMenuItems = provider.foodsForRestaurant(restaurant.restaurantId);
    final menuCategoryIds =
        allMenuItems.map((item) => item.categoryId).toSet().toList();
    final visibleItems = _selectedCategoryId == null
        ? allMenuItems
        : allMenuItems
            .where((item) => item.categoryId == _selectedCategoryId)
            .toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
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
            actions: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                child: CartIconButton(outlined: true),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSizes.sm),
                child: Material(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: isFavorite
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color:
                          isFavorite ? AppColors.error : AppColors.secondary,
                    ),
                    onPressed: _toggleFavorite,
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: RestaurantImageBanner(
                restaurant: restaurant,
                height: 220,
                iconSize: 64,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSizes.md),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Status + popular badges
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm + 4,
                        vertical: AppSizes.xs,
                      ),
                      decoration: BoxDecoration(
                        color: restaurant.isOpen
                            ? AppColors.accent
                            : AppColors.secondary,
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusFull),
                      ),
                      child: Text(
                        restaurant.isOpen ? 'Open Now' : 'Currently Closed',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textOnPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (restaurant.isPopular) ...[
                      const SizedBox(width: AppSizes.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.sm + 4,
                          vertical: AppSizes.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusFull),
                        ),
                        child: Text(
                          'Popular',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSizes.sm + 4),
                Text(
                  restaurant.restaurantName,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSizes.xs),
                    Expanded(
                      child: Text(
                        restaurant.location,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),

                // Stats card
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSizes.md,
                      horizontal: AppSizes.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatItem(
                            icon: Icons.star_rounded,
                            iconColor: AppColors.warning,
                            value: displayRating.toStringAsFixed(1),
                            label: restaurantReviews.isNotEmpty
                                ? '${restaurantReviews.length} '
                                    '${restaurantReviews.length == 1 ? 'review' : 'reviews'}'
                                : (restaurant.reviewCount > 0
                                    ? '${restaurant.reviewCount} reviews'
                                    : 'Rating'),
                          ),
                        ),
                        const SizedBox(
                          height: 40,
                          child: VerticalDivider(color: AppColors.border),
                        ),
                        Expanded(
                          child: _StatItem(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.secondary,
                            value: restaurant.estimatedDeliveryTime,
                            label: 'Delivery time',
                          ),
                        ),
                        const SizedBox(
                          height: 40,
                          child: VerticalDivider(color: AppColors.border),
                        ),
                        Expanded(
                          child: _StatItem(
                            icon: Icons.delivery_dining_rounded,
                            iconColor: restaurant.deliveryFee <= 0
                                ? AppColors.accent
                                : AppColors.primary,
                            value: restaurant.deliveryFee <= 0
                                ? 'Free'
                                : '\$${restaurant.deliveryFee.toStringAsFixed(2)}',
                            label: 'Delivery fee',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),

                // About
                Text('About', style: textTheme.titleLarge),
                const SizedBox(height: AppSizes.sm),
                Text(
                  restaurant.description.isNotEmpty
                      ? restaurant.description
                      : 'Fresh meals prepared to order.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSizes.lg),

                // Customer reviews link card
                Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ReviewScreen(restaurant: restaurant),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.md),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.16),
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMd),
                            ),
                            child: const Icon(
                              Icons.rate_review_rounded,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSizes.sm + 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reviews & Ratings',
                                  style: textTheme.titleMedium,
                                ),
                                Text(
                                  restaurantReviews.isEmpty
                                      ? 'Be the first to review after delivery'
                                      : '${displayRating.toStringAsFixed(1)} avg • '
                                          '${restaurantReviews.length} '
                                          '${restaurantReviews.length == 1 ? 'review' : 'reviews'}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),

                // Live Menu header
                Row(
                  children: [
                    Expanded(
                      child: Text('Menu', style: textTheme.titleLarge),
                    ),
                    Text(
                      '${visibleItems.length} '
                      '${visibleItems.length == 1 ? 'item' : 'items'}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),

                if (menuCategoryIds.length > 1) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: AppSizes.sm),
                          child: ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedCategoryId == null,
                            selectedColor: AppColors.primary,
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: _selectedCategoryId == null
                                  ? AppColors.textOnPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                            onSelected: (_) {
                              setState(() => _selectedCategoryId = null);
                            },
                          ),
                        ),
                        for (final categoryId in menuCategoryIds)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSizes.sm),
                            child: ChoiceChip(
                              label:
                                  Text(provider.categoryNameById(categoryId)),
                              selected: _selectedCategoryId == categoryId,
                              selectedColor: AppColors.primary,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                color: _selectedCategoryId == categoryId
                                    ? AppColors.textOnPrimary
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategoryId =
                                      _selectedCategoryId == categoryId
                                          ? null
                                          : categoryId;
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSizes.md - 4),
                ],

                if (visibleItems.isEmpty)
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.lg),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.restaurant_menu_rounded,
                            color: AppColors.secondary,
                            size: 40,
                          ),
                          const SizedBox(height: AppSizes.sm),
                          Text(
                            'No menu items yet',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            'This restaurant has not added dishes to this category yet.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < visibleItems.length; i++) ...[
                    FoodCard(
                      food: visibleItems[i],
                      restaurantName: restaurant.restaurantName,
                      onTap: () => _openFoodDetail(visibleItems[i]),
                    ),
                    if (i != visibleItems.length - 1)
                      const SizedBox(height: AppSizes.sm + 4),
                  ],
                const SizedBox(height: AppSizes.lg),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 22),
        const SizedBox(height: AppSizes.xs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(fontSize: 14),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
