import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/restaurant_card.dart';
import 'restaurant_detail_screen.dart';

/// Displays restaurants the customer has marked as favorites.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({
    super.key,
    required this.onBrowseRestaurants,
  });

  final VoidCallback onBrowseRestaurants;

  Future<void> _removeFavorite(
    BuildContext context,
    RestaurantModel restaurant,
  ) async {
    await context
        .read<AuthProvider>()
        .toggleFavoriteRestaurant(restaurant.restaurantId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Removed ${restaurant.restaurantName} from Favorites.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final restaurantProvider = context.watch<RestaurantProvider>();
    final favoriteIds = authProvider.user?.favoriteRestaurantIds ?? const [];
    final favorites = restaurantProvider.favoriteRestaurants(favoriteIds);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.md,
              AppSizes.md,
              AppSizes.md,
              AppSizes.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Favorites', style: textTheme.headlineMedium),
                const SizedBox(height: AppSizes.xs),
                Text(
                  favorites.isEmpty
                      ? 'Save restaurants you love for quick access.'
                      : '${favorites.length} saved '
                          '${favorites.length == 1 ? 'restaurant' : 'restaurants'}',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Expanded(
            child: favorites.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusFull),
                          ),
                          child: const Icon(
                            Icons.favorite_border_rounded,
                            size: 40,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSizes.md),
                        Text(
                          'No favorites yet',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSizes.xs),
                        Text(
                          'Tap the heart icon on any restaurant to save it here.',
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
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.md,
                      AppSizes.sm,
                      AppSizes.md,
                      AppSizes.lg,
                    ),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSizes.md),
                    itemBuilder: (context, index) {
                      final restaurant = favorites[index];
                      return RestaurantCard(
                        restaurant: restaurant,
                        isFavorite: true,
                        onFavoriteTap: () =>
                            _removeFavorite(context, restaurant),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => RestaurantDetailScreen(
                                restaurant: restaurant,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
