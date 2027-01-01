import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../models/restaurant_model.dart';

/// Displays a restaurant image when [RestaurantModel.imageUrl] is provided,
/// or a warm gradient + category icon fallback so offline mode looks crisp.
class RestaurantImageBanner extends StatelessWidget {
  const RestaurantImageBanner({
    super.key,
    required this.restaurant,
    this.height = 148,
    this.iconSize = 52,
  });

  final RestaurantModel restaurant;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = _buildFallback();

    return SizedBox(
      width: double.infinity,
      height: height,
      child: restaurant.imageUrl.isNotEmpty
          ? Image.network(
              restaurant.imageUrl,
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
    final style = _visualStyleFor(restaurant);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: style.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -18,
            child: Icon(
              style.icon,
              size: iconSize * 2.2,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSizes.md),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                style.icon,
                size: iconSize,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _BannerVisualStyle _visualStyleFor(RestaurantModel restaurant) {
    final primary = restaurant.categories.isNotEmpty
        ? restaurant.categories.first.toLowerCase()
        : '';

    if (primary.contains('pizza')) {
      return const _BannerVisualStyle(
        icon: Icons.local_pizza_rounded,
        colors: [Color(0xFFFF6B00), Color(0xFFB83B00)],
      );
    }
    if (primary.contains('burger')) {
      return const _BannerVisualStyle(
        icon: Icons.lunch_dining_rounded,
        colors: [Color(0xFF8D4E2A), Color(0xFF4E342E)],
      );
    }
    if (primary.contains('traditional')) {
      return const _BannerVisualStyle(
        icon: Icons.rice_bowl_rounded,
        colors: [Color(0xFFD84315), Color(0xFF5D2E1A)],
      );
    }
    if (primary.contains('breakfast')) {
      return const _BannerVisualStyle(
        icon: Icons.free_breakfast_rounded,
        colors: [Color(0xFFF57C00), Color(0xFF6D4C41)],
      );
    }
    if (primary.contains('dessert')) {
      return const _BannerVisualStyle(
        icon: Icons.icecream_rounded,
        colors: [Color(0xFF9C4221), Color(0xFF5D4037)],
      );
    }
    if (primary.contains('drink')) {
      return const _BannerVisualStyle(
        icon: Icons.local_cafe_rounded,
        colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
      );
    }
    if (primary.contains('lunch')) {
      return const _BannerVisualStyle(
        icon: Icons.eco_rounded,
        colors: [Color(0xFF388E3C), Color(0xFF4E342E)],
      );
    }
    return const _BannerVisualStyle(
      icon: Icons.restaurant_rounded,
      colors: [Color(0xFFFF8533), Color(0xFF4E342E)],
    );
  }
}

class _BannerVisualStyle {
  const _BannerVisualStyle({
    required this.icon,
    required this.colors,
  });

  final IconData icon;
  final List<Color> colors;
}

/// Reusable card displaying a restaurant's image, rating, ETA, fee,
/// location, categories, open/closed status, and favorite button.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    required this.isFavorite,
    required this.onFavoriteTap,
    this.compact = false,
  });

  final RestaurantModel restaurant;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final imageHeight = compact ? 124.0 : 148.0;

    final card = Card(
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
                RestaurantImageBanner(
                  restaurant: restaurant,
                  height: imageHeight,
                  iconSize: compact ? 38 : 48,
                ),
                // Availability badge
                Positioned(
                  top: AppSizes.sm,
                  left: AppSizes.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm + 2,
                      vertical: AppSizes.xs,
                    ),
                    decoration: BoxDecoration(
                      color: restaurant.isOpen
                          ? AppColors.accent
                          : AppColors.secondary,
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    ),
                    child: Text(
                      restaurant.isOpen ? 'Open' : 'Closed',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textOnPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                // Favorite heart toggle
                Positioned(
                  top: AppSizes.sm - 2,
                  right: AppSizes.sm - 2,
                  child: Material(
                    color: AppColors.surface.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      onPressed: onFavoriteTap,
                      icon: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFavorite
                            ? AppColors.error
                            : AppColors.secondary,
                        size: AppSizes.iconSm,
                      ),
                    ),
                  ),
                ),
                // Rating pill
                Positioned(
                  bottom: AppSizes.sm,
                  right: AppSizes.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm,
                      vertical: AppSizes.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          restaurant.rating.toStringAsFixed(1),
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!compact && restaurant.reviewCount > 0) ...[
                          Text(
                            ' (${restaurant.reviewCount})',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSizes.md - 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.restaurantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSizes.xs),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          restaurant.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xs + 2),
                  if (restaurant.categories.isNotEmpty) ...[
                    Text(
                      restaurant.categories.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                  ],
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        restaurant.estimatedDeliveryTime,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Icon(
                        Icons.delivery_dining_rounded,
                        size: 16,
                        color: restaurant.deliveryFee <= 0
                            ? AppColors.accent
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          restaurant.formattedDeliveryFee,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: restaurant.deliveryFee <= 0
                                ? AppColors.accent
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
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

    if (compact) {
      return SizedBox(width: 268, child: card);
    }
    return card;
  }
}
