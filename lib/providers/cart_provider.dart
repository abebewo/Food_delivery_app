import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_config.dart';
import '../models/cart_item_model.dart';
import '../models/food_model.dart';
import '../models/restaurant_model.dart';

/// Holds the customer's shopping cart state and persists it locally
/// using `SharedPreferences` so items survive app restarts.
///
/// One restaurant is allowed per cart so that delivery fee and Firestore
/// order creation (`orders.restaurantId`) stay clean and accurate.
class CartProvider extends ChangeNotifier {
  CartProvider({this.persistLocally = true});

  /// Can be set to `false` in isolated widget tests if desired.
  final bool persistLocally;

  final List<CartItemModel> _items = [];
  String? _restaurantId;
  String? _restaurantName;
  double _deliveryFee = 0.0;
  bool _isLoaded = false;

  List<CartItemModel> get items => List.unmodifiable(_items);
  String? get restaurantId => _restaurantId;
  String? get restaurantName => _restaurantName;
  double get deliveryFee => _items.isEmpty ? 0.0 : _deliveryFee;
  bool get isLoaded => _isLoaded;
  bool get isEmpty => _items.isEmpty;

  /// Sum of all item quantities (shown on the cart icon badge).
  int get totalItemCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  /// Subtotal = sum of each item's price × quantity.
  double get subtotal =>
      _items.fold(0.0, (sum, item) => sum + item.lineTotal);

  /// Total = Subtotal + Delivery Fee (0 when cart is empty).
  double get total => _items.isEmpty ? 0.0 : subtotal + _deliveryFee;

  String get formattedSubtotal => '\$${subtotal.toStringAsFixed(2)}';
  String get formattedDeliveryFee => deliveryFee <= 0
      ? 'Free delivery'
      : '\$${deliveryFee.toStringAsFixed(2)}';
  String get formattedTotal => '\$${total.toStringAsFixed(2)}';

  /// Returns true when adding an item from [targetRestaurantId] would
  /// conflict with the restaurant currently in the cart.
  bool isFromOtherRestaurant(String targetRestaurantId) {
    return _items.isNotEmpty &&
        _restaurantId != null &&
        _restaurantId != targetRestaurantId;
  }

  /// Returns the current quantity in the cart for [foodId].
  int quantityOf(String foodId) {
    for (final item in _items) {
      if (item.food.foodId == foodId) return item.quantity;
    }
    return 0;
  }

  /// Restores any previously saved cart from `SharedPreferences`.
  Future<void> loadCart() async {
    if (!persistLocally) {
      _isLoaded = true;
      notifyListeners();
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConfig.localCartKey);
      if (raw == null || raw.isEmpty) {
        _isLoaded = true;
        notifyListeners();
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final savedItems = (decoded['items'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .map(
              (entry) => CartItemModel.fromMap(Map<String, dynamic>.from(entry)),
            )
            .where((item) => item.food.foodId.isNotEmpty && item.quantity > 0)
            .toList();

        _items
          ..clear()
          ..addAll(savedItems);

        if (_items.isNotEmpty) {
          _restaurantId = decoded['restaurantId'] as String?;
          _restaurantName = decoded['restaurantName'] as String?;
          _deliveryFee = (decoded['deliveryFee'] as num?)?.toDouble() ?? 0.0;
        } else {
          _resetRestaurantMeta();
        }
      }
    } catch (_) {
      // If saved JSON is corrupted, start cleanly instead of crashing.
      _items.clear();
      _resetRestaurantMeta();
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// Adds [food] to the cart.
  ///
  /// Returns `false` if the item belongs to a different restaurant and
  /// [replaceExisting] is `false`, so the UI can ask the user first.
  bool addItem({
    required FoodModel food,
    required RestaurantModel restaurant,
    int quantity = 1,
    bool replaceExisting = false,
  }) {
    if (!food.isAvailable || quantity <= 0) return false;

    if (isFromOtherRestaurant(restaurant.restaurantId)) {
      if (!replaceExisting) return false;
      _items.clear();
    }

    _restaurantId = restaurant.restaurantId;
    _restaurantName = restaurant.restaurantName;
    _deliveryFee = restaurant.deliveryFee;

    final existingIndex =
        _items.indexWhere((item) => item.food.foodId == food.foodId);
    if (existingIndex >= 0) {
      final current = _items[existingIndex];
      final nextQuantity = (current.quantity + quantity).clamp(1, 99);
      _items[existingIndex] = current.copyWith(quantity: nextQuantity);
    } else {
      _items.add(CartItemModel(food: food, quantity: quantity.clamp(1, 99)));
    }

    notifyListeners();
    _saveCart();
    return true;
  }

  /// Restores a previously removed item (used by Undo snackbar).
  void restoreItem({
    required CartItemModel item,
    required String? restaurantId,
    required String? restaurantName,
    required double deliveryFee,
  }) {
    if (_items.isEmpty) {
      _restaurantId = restaurantId;
      _restaurantName = restaurantName;
      _deliveryFee = deliveryFee;
    }

    final existingIndex =
        _items.indexWhere((entry) => entry.food.foodId == item.food.foodId);
    if (existingIndex >= 0) {
      _items[existingIndex] = item;
    } else {
      _items.add(item);
    }
    notifyListeners();
    _saveCart();
  }

  void incrementQuantity(String foodId) {
    final index = _items.indexWhere((item) => item.food.foodId == foodId);
    if (index < 0) return;

    final current = _items[index];
    if (current.quantity >= 99) return;
    _items[index] = current.copyWith(quantity: current.quantity + 1);
    notifyListeners();
    _saveCart();
  }

  void decrementQuantity(String foodId) {
    final index = _items.indexWhere((item) => item.food.foodId == foodId);
    if (index < 0) return;

    final current = _items[index];
    if (current.quantity <= 1) {
      _items.removeAt(index);
      if (_items.isEmpty) _resetRestaurantMeta();
    } else {
      _items[index] = current.copyWith(quantity: current.quantity - 1);
    }
    notifyListeners();
    _saveCart();
  }

  /// Removes an item and returns it so callers can offer Undo.
  CartItemModel? removeItem(String foodId) {
    final index = _items.indexWhere((item) => item.food.foodId == foodId);
    if (index < 0) return null;

    final removed = _items.removeAt(index);
    if (_items.isEmpty) _resetRestaurantMeta();
    notifyListeners();
    _saveCart();
    return removed;
  }

  void clearCart() {
    if (_items.isEmpty) return;
    _items.clear();
    _resetRestaurantMeta();
    notifyListeners();
    _saveCart();
  }

  void _resetRestaurantMeta() {
    _restaurantId = null;
    _restaurantName = null;
    _deliveryFee = 0.0;
  }

  Future<void> _saveCart() async {
    if (!persistLocally) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_items.isEmpty) {
        await prefs.remove(AppConfig.localCartKey);
        return;
      }

      final payload = jsonEncode({
        'restaurantId': _restaurantId,
        'restaurantName': _restaurantName,
        'deliveryFee': _deliveryFee,
        'items': _items.map((item) => item.toMap()).toList(),
      });
      await prefs.setString(AppConfig.localCartKey, payload);
    } catch (_) {
      // Ignore storage write errors in demo environments.
    }
  }
}
