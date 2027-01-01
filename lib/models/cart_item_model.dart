import '../models/food_model.dart';

/// Represents a single line item inside the shopping cart.
class CartItemModel {
  const CartItemModel({
    required this.food,
    required this.quantity,
  });

  final FoodModel food;
  final int quantity;

  /// Price of this item multiplied by its quantity.
  double get lineTotal => food.price * quantity;

  String get formattedLineTotal => '\$${lineTotal.toStringAsFixed(2)}';

  CartItemModel copyWith({
    FoodModel? food,
    int? quantity,
  }) {
    return CartItemModel(
      food: food ?? this.food,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'food': food.toMap(),
      'quantity': quantity,
    };
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    final rawFood = map['food'];
    final foodMap = rawFood is Map
        ? Map<String, dynamic>.from(rawFood)
        : const <String, dynamic>{};

    return CartItemModel(
      food: FoodModel.fromMap(foodMap),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}
