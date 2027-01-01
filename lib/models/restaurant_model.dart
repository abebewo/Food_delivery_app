/// Represents a restaurant shown in the Home screen and Restaurants tab.
///
/// Matches the Firestore `restaurants` collection:
/// - restaurantId
/// - restaurantName
/// - description
/// - imageUrl
/// - location
/// - rating
/// - deliveryFee
/// - estimatedDeliveryTime
/// - isOpen
///
/// Extra helper fields (`categories`, `reviewCount`, `isPopular`) support
/// filtering, sorting, and badges with safe defaults.
class RestaurantModel {
  const RestaurantModel({
    required this.restaurantId,
    required this.restaurantName,
    required this.description,
    required this.location,
    required this.rating,
    required this.deliveryFee,
    required this.estimatedDeliveryTime,
    this.imageUrl = '',
    this.categories = const [],
    this.reviewCount = 0,
    this.isOpen = true,
    this.isPopular = false,
  });

  final String restaurantId;
  final String restaurantName;
  final String description;
  final String imageUrl;
  final String location;
  final List<String> categories;
  final double rating;
  final int reviewCount;
  final double deliveryFee;
  final String estimatedDeliveryTime;
  final bool isOpen;
  final bool isPopular;

  /// Human-readable delivery fee, e.g. `"Free delivery"` or `"$2.50"`.
  String get formattedDeliveryFee =>
      deliveryFee <= 0 ? 'Free delivery' : '\$${deliveryFee.toStringAsFixed(2)}';

  /// Approximate lower bound in minutes (used for "Fastest" sorting).
  int get minDeliveryMinutes {
    final match = RegExp(r'\d+').firstMatch(estimatedDeliveryTime);
    if (match == null) return 999;
    return int.tryParse(match.group(0)!) ?? 999;
  }

  /// Checks whether the restaurant belongs to the given category name.
  bool matchesCategory(String categoryName) {
    final target = categoryName.trim().toLowerCase();
    return categories.any((c) => c.trim().toLowerCase() == target);
  }

  /// Checks whether the restaurant matches a search query.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return restaurantName.toLowerCase().contains(q) ||
        location.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        categories.any((c) => c.toLowerCase().contains(q));
  }

  Map<String, dynamic> toMap() {
    return {
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'description': description,
      'imageUrl': imageUrl,
      'location': location,
      'categories': categories,
      'rating': rating,
      'reviewCount': reviewCount,
      'deliveryFee': deliveryFee,
      'estimatedDeliveryTime': estimatedDeliveryTime,
      'isOpen': isOpen,
      'isPopular': isPopular,
    };
  }

  factory RestaurantModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawCategories = (map['categories'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();

    return RestaurantModel(
      restaurantId: (map['restaurantId'] as String?)?.isNotEmpty == true
          ? map['restaurantId'] as String
          : (documentId ?? ''),
      restaurantName: map['restaurantName'] as String? ?? 'Restaurant',
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      location: map['location'] as String? ?? 'City Center',
      categories: rawCategories,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      estimatedDeliveryTime:
          map['estimatedDeliveryTime'] as String? ?? '25–35 min',
      isOpen: map['isOpen'] as bool? ?? true,
      isPopular: map['isPopular'] as bool? ?? false,
    );
  }
}
