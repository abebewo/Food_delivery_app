import 'package:flutter/foundation.dart';

import '../core/constants/app_config.dart';
import '../core/constants/demo_data.dart';
import '../models/category_model.dart';
import '../models/food_model.dart';
import '../models/restaurant_model.dart';
import '../services/database_service.dart';

/// Sorting modes offered on the Restaurants tab.
enum RestaurantSortOption {
  recommended('Recommended'),
  rating('Top Rated'),
  fastest('Fastest'),
  lowestFee('Lowest Fee');

  const RestaurantSortOption(this.label);
  final String label;
}

/// Manages categories, restaurants, search, filtering, and sorting.
///
/// Screens read state via `context.watch<RestaurantProvider>()` and trigger
/// actions via `context.read<RestaurantProvider>()`.
class RestaurantProvider extends ChangeNotifier {
  RestaurantProvider({DatabaseService? databaseService})
      : _databaseService = databaseService ?? DatabaseService();

  final DatabaseService _databaseService;

  List<CategoryModel> _categories = const [];
  List<RestaurantModel> _restaurants = const [];
  List<FoodModel> _foods = const [];
  String _searchQuery = '';
  String? _selectedCategory; // null means "All"
  RestaurantSortOption _sortOption = RestaurantSortOption.recommended;
  bool _isLoading = false;
  bool _usingDemoData = true;
  String? _errorMessage;

  List<CategoryModel> get categories => _categories;
  List<RestaurantModel> get restaurants => _restaurants;
  List<FoodModel> get foods => _foods;
  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;
  RestaurantSortOption get sortOption => _sortOption;
  bool get isLoading => _isLoading;
  bool get usingDemoData => _usingDemoData;
  String? get errorMessage => _errorMessage;

  /// Loads categories and restaurants from Firestore when available,
  /// falling back to local demo data so the app works immediately offline.
  Future<void> loadData({bool forceRefresh = false}) async {
    if (_isLoading && !forceRefresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConfig.useFirebase) {
        final remoteCategories = await _databaseService.getCategories();
        final remoteRestaurants = await _databaseService.getRestaurants();
        final remoteFoods = await _databaseService.getFoods();

        if (remoteCategories.isNotEmpty ||
            remoteRestaurants.isNotEmpty ||
            remoteFoods.isNotEmpty) {
          _categories = remoteCategories.isNotEmpty
              ? remoteCategories
              : DemoData.categories;
          _restaurants = remoteRestaurants.isNotEmpty
              ? remoteRestaurants
              : DemoData.restaurants;
          _foods = remoteFoods.isNotEmpty ? remoteFoods : DemoData.foods;
          _usingDemoData = remoteRestaurants.isEmpty && remoteFoods.isEmpty;
        } else {
          _categories = DemoData.categories;
          _restaurants = DemoData.restaurants;
          _foods = DemoData.foods;
          _usingDemoData = true;
        }
      } else {
        _categories = DemoData.categories;
        _restaurants = DemoData.restaurants;
        _foods = DemoData.foods;
        _usingDemoData = true;
      }
    } catch (error) {
      // Keep the user experience smooth with demo fallback while recording error.
      _errorMessage = 'Could not load live restaurants. Showing demo data.';
      _categories = DemoData.categories;
      _restaurants = DemoData.restaurants;
      _foods = DemoData.foods;
      _usingDemoData = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Restaurants highlighted in the Home screen "Popular" carousel.
  List<RestaurantModel> get popularRestaurants {
    final popular = _restaurants.where((r) => r.isPopular).toList();
    return popular.isNotEmpty ? popular : _restaurants.take(4).toList();
  }

  /// Restaurants ordered by highest customer rating first.
  List<RestaurantModel> get topRatedRestaurants {
    final sorted = List<RestaurantModel>.from(_restaurants)
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return sorted;
  }

  /// Restaurants matching the active search query, category filter, and sort.
  List<RestaurantModel> get filteredRestaurants {
    final results = _restaurants.where((restaurant) {
      final matchesCategory = _selectedCategory == null ||
          restaurant.matchesCategory(_selectedCategory!);
      final matchesQuery = restaurant.matchesQuery(_searchQuery);
      return matchesCategory && matchesQuery;
    }).toList();

    switch (_sortOption) {
      case RestaurantSortOption.rating:
        results.sort((a, b) => b.rating.compareTo(a.rating));
      case RestaurantSortOption.fastest:
        results.sort(
          (a, b) => a.minDeliveryMinutes.compareTo(b.minDeliveryMinutes),
        );
      case RestaurantSortOption.lowestFee:
        results.sort((a, b) => a.deliveryFee.compareTo(b.deliveryFee));
      case RestaurantSortOption.recommended:
        results.sort((a, b) {
          if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
          if (a.isPopular != b.isPopular) return a.isPopular ? -1 : 1;
          return b.rating.compareTo(a.rating);
        });
    }

    return results;
  }

  /// Returns only restaurants whose IDs are in [favoriteIds].
  List<RestaurantModel> favoriteRestaurants(List<String> favoriteIds) {
    final idSet = favoriteIds.toSet();
    return _restaurants
        .where((restaurant) => idSet.contains(restaurant.restaurantId))
        .toList();
  }

  /// Featured available dishes for the Home screen "Recommended Food" row.
  List<FoodModel> get recommendedFoods {
    final recommended =
        _foods.where((food) => food.isRecommended && food.isAvailable).toList();
    if (recommended.isNotEmpty) return recommended;
    final available = _foods.where((food) => food.isAvailable).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return available.take(6).toList();
  }

  /// Returns all food items that belong to [categoryId].
  List<FoodModel> foodsForCategory(
    String categoryId, {
    String query = '',
    bool availableOnly = false,
  }) {
    return _foods.where((food) {
      if (food.categoryId != categoryId) return false;
      if (availableOnly && !food.isAvailable) return false;
      return food.matchesQuery(query);
    }).toList();
  }

  /// Returns all food items sold by [restaurantId].
  List<FoodModel> foodsForRestaurant(
    String restaurantId, {
    String? categoryId,
  }) {
    return _foods.where((food) {
      if (food.restaurantId != restaurantId) return false;
      if (categoryId != null && food.categoryId != categoryId) return false;
      return true;
    }).toList();
  }

  /// Finds a restaurant by ID, or returns null if missing.
  RestaurantModel? restaurantById(String restaurantId) {
    for (final restaurant in _restaurants) {
      if (restaurant.restaurantId == restaurantId) return restaurant;
    }
    return null;
  }

  /// Finds a category by ID, or returns null if missing.
  CategoryModel? categoryById(String categoryId) {
    for (final category in _categories) {
      if (category.categoryId == categoryId) return category;
    }
    return null;
  }

  /// Returns a category's display name for a given [categoryId].
  String categoryNameById(String categoryId) {
    return categoryById(categoryId)?.categoryName ?? 'Menu';
  }

  // ---------------------------------------------------------------------------
  // Restaurant Administrator management methods (Phase 9)
  // ---------------------------------------------------------------------------

  /// Updates restaurant metadata in local state (and Firestore if connected).
  Future<void> updateRestaurant(RestaurantModel updated) async {
    final list = List<RestaurantModel>.from(_restaurants);
    final index = list.indexWhere(
      (r) => r.restaurantId == updated.restaurantId,
    );
    if (index >= 0) {
      list[index] = updated;
    } else {
      list.add(updated);
    }
    _restaurants = list;
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.saveRestaurant(updated);
    }
  }

  /// Adds a new food category.
  Future<void> addCategory(CategoryModel category) async {
    final list = List<CategoryModel>.from(_categories)..add(category);
    _categories = list;
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.saveCategory(category);
    }
  }

  /// Adds a new food item to a restaurant's menu.
  Future<void> addFood(FoodModel food) async {
    final list = List<FoodModel>.from(_foods)..insert(0, food);
    _foods = list;
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.saveFood(food);
    }
  }

  /// Updates an existing food item's details.
  Future<void> updateFood(FoodModel updated) async {
    final list = List<FoodModel>.from(_foods);
    final index = list.indexWhere((f) => f.foodId == updated.foodId);
    if (index < 0) return;
    list[index] = updated;
    _foods = list;
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.saveFood(updated);
    }
  }

  /// Removes a food item from the menu.
  Future<void> deleteFood(String foodId) async {
    _foods = _foods.where((f) => f.foodId != foodId).toList();
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.deleteFood(foodId);
    }
  }

  /// Quickly toggles whether a food item is available to order.
  Future<void> toggleFoodAvailability(String foodId) async {
    final index = _foods.indexWhere((f) => f.foodId == foodId);
    if (index < 0) return;
    final current = _foods[index];
    final updated = FoodModel(
      foodId: current.foodId,
      restaurantId: current.restaurantId,
      categoryId: current.categoryId,
      foodName: current.foodName,
      description: current.description,
      price: current.price,
      imageUrl: current.imageUrl,
      rating: current.rating,
      isAvailable: !current.isAvailable,
      isRecommended: current.isRecommended,
    );
    await updateFood(updated);
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String? categoryName) {
    if (_selectedCategory == categoryName) {
      _selectedCategory = null;
    } else {
      _selectedCategory = categoryName;
    }
    notifyListeners();
  }

  void setSortOption(RestaurantSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _sortOption = RestaurantSortOption.recommended;
    notifyListeners();
  }

  /// Applies a category filter explicitly (without toggling it off).
  void applyCategoryFilter(String? categoryName) {
    _selectedCategory = categoryName;
    notifyListeners();
  }

  /// Applies a search query explicitly (used when jumping from Home search).
  void applySearchAndClearCategory(String query) {
    _selectedCategory = null;
    _searchQuery = query;
    notifyListeners();
  }
}
