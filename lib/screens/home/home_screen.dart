import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/demo_data.dart';
import '../../models/category_model.dart';
import '../../models/food_model.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/category_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/food_card.dart';
import '../../widgets/restaurant_card.dart';
import '../food/category_foods_screen.dart';
import '../food/food_detail_screen.dart';
import '../restaurants/restaurant_detail_screen.dart';

/// Main customer home screen (Phase 3).
///
/// Includes:
/// - App logo, name, delivery location picker, and cart shortcut
/// - Search bar that jumps straight to filtered restaurants
/// - Promotional banner
/// - Food categories horizontal strip
/// - Popular restaurants carousel
/// - Top-rated restaurants list
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenRestaurants,
  });

  /// Switches the bottom navigation bar to the Restaurants tab.
  final VoidCallback onOpenRestaurants;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openRestaurantDetail(RestaurantModel restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
      ),
    );
  }

  void _submitSearch(String value) {
    context.read<RestaurantProvider>().applySearchAndClearCategory(value.trim());
    widget.onOpenRestaurants();
  }

  void _openCategory(CategoryModel category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryFoodsScreen(initialCategory: category),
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

  void _openAllRestaurants() {
    context.read<RestaurantProvider>().clearFilters();
    widget.onOpenRestaurants();
  }

  Future<void> _showLocationSheet() async {
    final authProvider = context.read<AuthProvider>();
    final customController = TextEditingController(
      text: authProvider.defaultAddressText ?? '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSizes.lg,
            AppSizes.xs,
            AppSizes.lg,
            MediaQuery.of(sheetContext).viewInsets.bottom + AppSizes.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Delivery Location',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Choose an area or type your delivery address.',
                  style: Theme.of(sheetContext).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: customController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Street / Neighborhood',
                    hintText: 'e.g. Bole Medhanialem, House 12',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                CustomButton(
                  label: 'Save Location',
                  icon: Icons.check_rounded,
                  onPressed: () async {
                    final text = customController.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(sheetContext).pop();
                    final saved =
                        await authProvider.setDefaultDeliveryAddress(text);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            saved
                                ? 'Delivery location updated to $text.'
                                : 'Could not update delivery location.',
                          ),
                        ),
                      );
                  },
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  'Popular areas',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  spacing: AppSizes.sm,
                  runSpacing: AppSizes.sm,
                  children: DemoData.suggestedLocations.map((location) {
                    return ActionChip(
                      avatar: const Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      label: Text(location),
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        final saved = await authProvider
                            .setDefaultDeliveryAddress(location);
                        if (!mounted) return;
                        if (saved) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content:
                                    Text('Delivery location set to $location.'),
                              ),
                            );
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );

    customController.dispose();
  }

  Future<void> _toggleFavorite(RestaurantModel restaurant) async {
    final added = await context
        .read<AuthProvider>()
        .toggleFavoriteRestaurant(restaurant.restaurantId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added
                ? 'Added ${restaurant.restaurantName} to Favorites.'
                : 'Removed ${restaurant.restaurantName} from Favorites.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final restaurantProvider = context.watch<RestaurantProvider>();
    final textTheme = Theme.of(context).textTheme;

    final userFirstName =
        authProvider.user?.fullName.trim().split(' ').first ?? 'there';
    final deliveryLocation =
        authProvider.defaultAddressText ?? 'Select delivery location';
    final popular = restaurantProvider.popularRestaurants;
    final recommendedFoods = restaurantProvider.recommendedFoods;
    final topRated = restaurantProvider.topRatedRestaurants.take(4).toList();

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => restaurantProvider.loadData(forceRefresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSizes.md,
            AppSizes.md,
            AppSizes.md,
            AppSizes.lg,
          ),
          children: [
            // Header: logo + name + cart shortcut
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  child: const Icon(
                    Icons.delivery_dining_rounded,
                    color: AppColors.textOnPrimary,
                  ),
                ),
                const SizedBox(width: AppSizes.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.appName,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                      Text(
                        'Hi, $userFirstName — hungry today?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const CartIconButton(outlined: true),
              ],
            ),
            const SizedBox(height: AppSizes.md),

            // Delivery location bar
            InkWell(
              onTap: _showLocationSheet,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.md - 4,
                  vertical: AppSizes.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: AppSizes.iconSm,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Deliver to',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            deliveryLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.md),

            // Search bar
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Search restaurants, pizza, burgers...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                  ),
                  onPressed: () => _submitSearch(_searchController.text),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.lg),

            // Promotional banner
            _PromoBanner(onExploreTap: _openAllRestaurants),
            const SizedBox(height: AppSizes.lg),

            if (restaurantProvider.isLoading &&
                restaurantProvider.restaurants.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSizes.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // Categories section
              _SectionHeader(
                title: 'Food Categories',
                actionLabel: 'See all',
                onActionTap: _openAllRestaurants,
              ),
              const SizedBox(height: AppSizes.sm + 2),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0;
                        i < restaurantProvider.categories.length;
                        i++) ...[
                      CategoryCard(
                        category: restaurantProvider.categories[i],
                        onTap: () => _openCategory(
                          restaurantProvider.categories[i],
                        ),
                      ),
                      if (i != restaurantProvider.categories.length - 1)
                        const SizedBox(width: AppSizes.sm),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.lg),

              // Popular restaurants horizontal carousel
              _SectionHeader(
                title: 'Popular Restaurants',
                actionLabel: 'See all',
                onActionTap: _openAllRestaurants,
              ),
              const SizedBox(height: AppSizes.sm + 2),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < popular.length; i++) ...[
                      RestaurantCard(
                        restaurant: popular[i],
                        compact: true,
                        isFavorite:
                            authProvider.isFavorite(popular[i].restaurantId),
                        onFavoriteTap: () => _toggleFavorite(popular[i]),
                        onTap: () => _openRestaurantDetail(popular[i]),
                      ),
                      if (i != popular.length - 1)
                        const SizedBox(width: AppSizes.md - 4),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.lg),

              // Recommended food horizontal carousel
              if (recommendedFoods.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Recommended Food',
                  actionLabel: restaurantProvider.categories.isNotEmpty
                      ? 'Browse'
                      : null,
                  onActionTap: restaurantProvider.categories.isNotEmpty
                      ? () => _openCategory(restaurantProvider.categories.first)
                      : null,
                ),
                const SizedBox(height: AppSizes.sm + 2),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < recommendedFoods.length; i++) ...[
                        FoodCard(
                          food: recommendedFoods[i],
                          compact: true,
                          restaurantName: restaurantProvider
                                  .restaurantById(
                                    recommendedFoods[i].restaurantId,
                                  )
                                  ?.restaurantName ??
                              'FoodExpress Partner',
                          onTap: () => _openFoodDetail(recommendedFoods[i]),
                        ),
                        if (i != recommendedFoods.length - 1)
                          const SizedBox(width: AppSizes.md - 4),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
              ],

              // Top-rated restaurants section
              _SectionHeader(
                title: 'Top-Rated Restaurants',
                actionLabel: 'Sort by rating',
                onActionTap: () {
                  context
                      .read<RestaurantProvider>()
                      .setSortOption(RestaurantSortOption.rating);
                  widget.onOpenRestaurants();
                },
              ),
              const SizedBox(height: AppSizes.sm + 2),
              for (int i = 0; i < topRated.length; i++) ...[
                RestaurantCard(
                  restaurant: topRated[i],
                  isFavorite:
                      authProvider.isFavorite(topRated[i].restaurantId),
                  onFavoriteTap: () => _toggleFavorite(topRated[i]),
                  onTap: () => _openRestaurantDetail(topRated[i]),
                ),
                if (i != topRated.length - 1)
                  const SizedBox(height: AppSizes.md),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onExploreTap});

  final VoidCallback onExploreTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSizes.md + 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.sm,
                    vertical: AppSizes.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                  ),
                  child: Text(
                    'FREE DELIVERY DEAL',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textOnPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  'Hot meals delivered in 25 min',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.textOnPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Explore local favorites near you today.',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: AppSizes.md - 2),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.sm,
                    ),
                  ),
                  onPressed: onExploreTap,
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: const Text('Browse Now'),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.fastfood_rounded,
              size: 38,
              color: AppColors.textOnPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
