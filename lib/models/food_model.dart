/// Represents a food item sold by a restaurant.
///
/// Matches the Firestore `foods` collection:
/// - foodId
/// - restaurantId
/// - categoryId
/// - foodName
/// - description
/// - price
/// - imageUrl
/// - rating
/// - isAvailable
class FoodModel {
  const FoodModel({
    required this.foodId,
    required this.restaurantId,
    required this.categoryId,
    required this.foodName,
    required this.description,
    required this.price,
    this.imageUrl = '',
    this.rating = 0.0,
    this.isAvailable = true,
    this.isRecommended = false,
  });

  final String foodId;
  final String restaurantId;
  final String categoryId;
  final String foodName;
  final String description;
  final double price;
  final String imageUrl;
  final double rating;
  final bool isAvailable;
  final bool isRecommended;

  /// Human-readable price, e.g. `"$12.50"`.
  String get formattedPrice => '\$${price.toStringAsFixed(2)}';

  /// Returns true when the food name or description matches [query].
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return foodName.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q);
  }

  Map<String, dynamic> toMap() {
    return {
      'foodId': foodId,
      'restaurantId': restaurantId,
      'categoryId': categoryId,
      'foodName': foodName,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'rating': rating,
      'isAvailable': isAvailable,
      'isRecommended': isRecommended,
    };
  }

  factory FoodModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return FoodModel(
      foodId: (map['foodId'] as String?)?.isNotEmpty == true
          ? map['foodId'] as String
          : (documentId ?? ''),
      restaurantId: map['restaurantId'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? '',
      foodName: map['foodName'] as String? ?? 'Food Item',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['imageUrl'] as String? ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      isAvailable: map['isAvailable'] as bool? ?? true,
      isRecommended: map['isRecommended'] as bool? ?? false,
    );
  }
}
