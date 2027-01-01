import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../models/food_model.dart';

/// Displays a food photo when [FoodModel.imageUrl] is provided, or a warm
/// gradient + category icon fallback so the app stays crisp offline.
class FoodImageBanner extends StatelessWidget {
  const FoodImageBanner({
    super.key,
    required this.food,
    this.width,
    this.height = 116,
    this.iconSize = 36,
    this.categoryIcon,
  });

  final FoodModel food;
  final double? width;
  final double height;
  final double iconSize;
  final IconData? categoryIcon;

  @override
  Widget build(BuildContext context) {
    final fallback = _buildFallback();

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: food.imageUrl.isNotEmpty
          ? Image.network(
              food.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return fallback;
              },
            )
          : fallback,
    );
  }

  Widget _buildFallback() {
    final colors = _gradientFor(food.categoryId);
    final icon = categoryIcon ?? _iconFor(food.categoryId);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppSizes.sm + 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String categoryId) {
    switch (categoryId) {
      case 'cat_breakfast':
        return Icons.free_breakfast_rounded;
      case 'cat_lunch':
        return Icons.lunch_dining_rounded;
      case 'cat_dinner':
        return Icons.dinner_dining_rounded;
      case 'cat_fast_food':
        return Icons.fastfood_rounded;
      case 'cat_pizza':
        return Icons.local_pizza_rounded;
      case 'cat_burger':
        return Icons.lunch_dining_outlined;
      case 'cat_traditional':
        return Icons.rice_bowl_rounded;
      case 'cat_drinks':
        return Icons.local_cafe_rounded;
      case 'cat_desserts':
        return Icons.icecream_rounded;
      default:
        return Icons.restaurant_menu_rounded;
    }
  }

  List<Color> _gradientFor(String categoryId) {
    switch (categoryId) {
      case 'cat_pizza':
        return const [Color(0xFFFF6B00), Color(0xFFB83B00)];
      case 'cat_burger':
        return const [Color(0xFF8D4E2A), Color(0xFF4E342E)];
      case 'cat_traditional':
        return const [Color(0xFFD84315), Color(0xFF5D2E1A)];
      case 'cat_breakfast':
        return const [Color(0xFFF57C00), Color(0xFF6D4C41)];
      case 'cat_lunch':
        return const [Color(0xFF388E3C), Color(0xFF1B5E20)];
      case 'cat_dinner':
        return const [Color(0xFFBF360C), Color(0xFF4E342E)];
      case 'cat_drinks':
        return const [Color(0xFF2E7D32), Color(0xFF004D40)];
      case 'cat_desserts':
        return const [Color(0xFF9C4221), Color(0xFF5D4037)];
      default:
        return const [Color(0xFFFF8533), Color(0xFF4E342E)];
    }
  }
}

/// Reusable card displaying a food item.
///
/// Use [compact] = `true` for horizontal Home carousels, and `false`
/// for vertical lists in Category and Restaurant detail screens.
class FoodCard extends StatelessWidget {
  const FoodCard({
    super.key,
    required this.food,
    required this.restaurantName,
    required this.onTap,
    this.compact = false,
  });

  final FoodModel food;
  final String restaurantName;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _buildCompactCard(context);
    }
    return _buildHorizontalCard(context);
  }

  Widget _buildCompactCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: 204,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  FoodImageBanner(
                    food: food,
                    height: 112,
                    iconSize: 32,
                  ),
                  Positioned(
                    bottom: AppSizes.sm,
                    right: AppSizes.sm,
                    child: _RatingBadge(rating: food.rating),
                  ),
                  if (!food.isAvailable)
                    const Positioned(
                      top: AppSizes.sm,
                      left: AppSizes.sm,
                      child: _AvailabilityBadge(isAvailable: false),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(AppSizes.sm + 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.foodName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Row(
                      children: [
                        Text(
                          food.formattedPrice,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: food.isAvailable
                                ? AppColors.primary
                                : AppColors.surfaceMuted,
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusSm),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: food.isAvailable
                                ? AppColors.textOnPrimary
                                : AppColors.textSecondary,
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
      ),
    );
  }

  Widget _buildHorizontalCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.sm + 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: Stack(
                  children: [
                    FoodImageBanner(
                      food: food,
                      width: 96,
                      height: 96,
                      iconSize: 30,
                    ),
                    if (!food.isAvailable)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.45),
                          alignment: Alignment.center,
                          child: Text(
                            'Sold out',
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.md - 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            food.foodName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: AppSizes.xs),
                        _RatingBadge(rating: food.rating),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      food.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Row(
                      children: [
                        Text(
                          food.formattedPrice,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        _AvailabilityBadge(isAvailable: food.isAvailable),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 14,
            color: AppColors.warning,
          ),
          const SizedBox(width: 2),
          Text(
            rating.toStringAsFixed(1),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: isAvailable
            ? AppColors.accent.withValues(alpha: 0.12)
            : AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Text(
        isAvailable ? 'Available' : 'Unavailable',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isAvailable ? AppColors.accent : AppColors.error,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
