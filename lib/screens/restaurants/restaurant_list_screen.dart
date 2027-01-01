import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../widgets/restaurant_card.dart';
import 'restaurant_detail_screen.dart';

/// Displays all restaurants with search, category filtering, and sorting.
class RestaurantListScreen extends StatefulWidget {
  const RestaurantListScreen({super.key});

  @override
  State<RestaurantListScreen> createState() => _RestaurantListScreenState();
}

class _RestaurantListScreenState extends State<RestaurantListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _syncSearchField(String providerQuery) {
    if (!_searchFocusNode.hasFocus &&
        _searchController.text != providerQuery) {
      _searchController.value = TextEditingValue(
        text: providerQuery,
        selection: TextSelection.collapsed(offset: providerQuery.length),
      );
    }
  }

  void _openDetail(RestaurantModel restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
      ),
    );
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
    final restaurantProvider = context.watch<RestaurantProvider>();
    final authProvider = context.watch<AuthProvider>();
    final restaurants = restaurantProvider.filteredRestaurants;
    final categories = restaurantProvider.categories;
    final textTheme = Theme.of(context).textTheme;

    _syncSearchField(restaurantProvider.searchQuery);

    return SafeArea(
      child: Column(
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
                Text('Restaurants', style: textTheme.headlineMedium),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Search, filter by category, or sort by rating.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: restaurantProvider.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Search by restaurant name or area...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: restaurantProvider.searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              restaurantProvider.setSearchQuery('');
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),

          // Category filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSizes.sm),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: restaurantProvider.selectedCategory == null,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: restaurantProvider.selectedCategory == null
                          ? AppColors.textOnPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    showCheckmark: false,
                    onSelected: (_) =>
                        restaurantProvider.applyCategoryFilter(null),
                  ),
                ),
                for (final category in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSizes.sm),
                    child: ChoiceChip(
                      label: Text(category.categoryName),
                      selected: restaurantProvider.selectedCategory ==
                          category.categoryName,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: restaurantProvider.selectedCategory ==
                                category.categoryName
                            ? AppColors.textOnPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => restaurantProvider
                          .selectCategory(category.categoryName),
                    ),
                  ),
              ],
            ),
          ),

          // Sort bar + count
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${restaurants.length} '
                    '${restaurants.length == 1 ? 'restaurant' : 'restaurants'}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                PopupMenuButton<RestaurantSortOption>(
                  tooltip: 'Sort restaurants',
                  onSelected: restaurantProvider.setSortOption,
                  itemBuilder: (context) {
                    return RestaurantSortOption.values.map((option) {
                      final isCurrent =
                          option == restaurantProvider.sortOption;
                      return PopupMenuItem<RestaurantSortOption>(
                        value: option,
                        child: Row(
                          children: [
                            Icon(
                              isCurrent
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 18,
                              color: isCurrent
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSizes.sm),
                            Text(option.label),
                          ],
                        ),
                      );
                    }).toList();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm + 4,
                      vertical: AppSizes.xs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sort_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSizes.xs),
                        Text(
                          restaurantProvider.sortOption.label,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (restaurantProvider.errorMessage != null)
            Container(
              margin: const EdgeInsets.fromLTRB(
                AppSizes.md,
                0,
                AppSizes.md,
                AppSizes.sm,
              ),
              padding: const EdgeInsets.all(AppSizes.sm + 2),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      restaurantProvider.errorMessage!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => restaurantProvider.loadData(forceRefresh: true),
              child: restaurantProvider.isLoading &&
                      restaurantProvider.restaurants.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : restaurants.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(AppSizes.xl),
                          children: [
                            const SizedBox(height: AppSizes.xl),
                            const Icon(
                              Icons.search_off_rounded,
                              size: 64,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(height: AppSizes.md),
                            Text(
                              'No matching restaurants',
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSizes.xs),
                            Text(
                              'Try another search term or clear your category filter.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppSizes.lg),
                            ElevatedButton.icon(
                              onPressed: () {
                                _searchController.clear();
                                restaurantProvider.clearFilters();
                              },
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Clear Filters'),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSizes.md,
                            AppSizes.sm,
                            AppSizes.md,
                            AppSizes.lg,
                          ),
                          itemCount: restaurants.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSizes.md),
                          itemBuilder: (context, index) {
                            final restaurant = restaurants[index];
                            return RestaurantCard(
                              restaurant: restaurant,
                              isFavorite: authProvider
                                  .isFavorite(restaurant.restaurantId),
                              onFavoriteTap: () => _toggleFavorite(restaurant),
                              onTap: () => _openDetail(restaurant),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
