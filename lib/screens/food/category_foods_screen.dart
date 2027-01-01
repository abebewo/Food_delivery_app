import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/category_model.dart';
import '../../models/food_model.dart';
import '../../providers/restaurant_provider.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/food_card.dart';
import 'food_detail_screen.dart';

/// Displays all food items belonging to a selected category (Phase 4).
///
/// Customers can also switch categories via top chips, search dishes by name,
/// and toggle an "Available only" filter.
class CategoryFoodsScreen extends StatefulWidget {
  const CategoryFoodsScreen({
    super.key,
    required this.initialCategory,
  });

  final CategoryModel initialCategory;

  @override
  State<CategoryFoodsScreen> createState() => _CategoryFoodsScreenState();
}

class _CategoryFoodsScreenState extends State<CategoryFoodsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late String _activeCategoryId;
  String _searchQuery = '';
  bool _availableOnly = false;

  @override
  void initState() {
    super.initState();
    _activeCategoryId = widget.initialCategory.categoryId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final provider = context.watch<RestaurantProvider>();
    final categories = provider.categories;
    final activeCategory =
        provider.categoryById(_activeCategoryId) ?? widget.initialCategory;
    final foods = provider.foodsForCategory(
      activeCategory.categoryId,
      query: _searchQuery,
      availableOnly: _availableOnly,
    );
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(activeCategory.categoryName),
        actions: const [
          CartIconButton(),
          SizedBox(width: AppSizes.xs),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.md,
              AppSizes.xs,
              AppSizes.md,
              AppSizes.sm,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText:
                    'Search ${activeCategory.categoryName.toLowerCase()} items...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
              ),
            ),
          ),

          // Category switcher chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
            child: Row(
              children: [
                for (final category in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSizes.sm),
                    child: ChoiceChip(
                      label: Text(category.categoryName),
                      selected:
                          category.categoryId == activeCategory.categoryId,
                      selectedColor: AppColors.primary,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: category.categoryId == activeCategory.categoryId
                            ? AppColors.textOnPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _activeCategoryId = category.categoryId;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Item count + available-only toggle
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${foods.length} ${foods.length == 1 ? 'item' : 'items'}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Available only'),
                  selected: _availableOnly,
                  selectedColor: AppColors.accent.withValues(alpha: 0.16),
                  checkmarkColor: AppColors.accent,
                  labelStyle: textTheme.bodySmall?.copyWith(
                    color: _availableOnly
                        ? AppColors.accent
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (selected) {
                    setState(() => _availableOnly = selected);
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: foods.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    children: [
                      const SizedBox(height: AppSizes.xl),
                      Icon(
                        activeCategory.icon,
                        size: 64,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(height: AppSizes.md),
                      Text(
                        'No items found',
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSizes.xs),
                      Text(
                        'Try a different search term or turn off filters.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSizes.lg),
                      ElevatedButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _availableOnly = false;
                          });
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Clear Filters'),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.md,
                      AppSizes.sm,
                      AppSizes.md,
                      AppSizes.lg,
                    ),
                    itemCount: foods.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSizes.sm + 4),
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      final restaurantName =
                          provider.restaurantById(food.restaurantId)
                                  ?.restaurantName ??
                              'FoodExpress Partner';
                      return FoodCard(
                        food: food,
                        restaurantName: restaurantName,
                        onTap: () => _openFoodDetail(food),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
