import 'package:material_ui/material_ui.dart';

/// Represents a food category (e.g. Pizza, Burger, Traditional Food).
///
/// Matches the Firestore `categories` collection:
/// - categoryId
/// - categoryName
/// - imageUrl
class CategoryModel {
  const CategoryModel({
    required this.categoryId,
    required this.categoryName,
    this.imageUrl = '',
    this.iconName = 'restaurant',
  });

  final String categoryId;
  final String categoryName;
  final String imageUrl;
  final String iconName;

  /// Maps a stored string key to a Material icon for clean offline display.
  IconData get icon {
    switch (iconName) {
      case 'breakfast':
        return Icons.free_breakfast_rounded;
      case 'lunch':
        return Icons.lunch_dining_rounded;
      case 'dinner':
        return Icons.dinner_dining_rounded;
      case 'fast_food':
        return Icons.fastfood_rounded;
      case 'pizza':
        return Icons.local_pizza_rounded;
      case 'burger':
        return Icons.lunch_dining_outlined;
      case 'traditional':
        return Icons.rice_bowl_rounded;
      case 'drinks':
        return Icons.local_cafe_rounded;
      case 'desserts':
        return Icons.icecream_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'categoryId': categoryId,
      'categoryName': categoryName,
      'imageUrl': imageUrl,
      'iconName': iconName,
    };
  }

  factory CategoryModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return CategoryModel(
      categoryId: (map['categoryId'] as String?)?.isNotEmpty == true
          ? map['categoryId'] as String
          : (documentId ?? ''),
      categoryName: map['categoryName'] as String? ?? 'Category',
      imageUrl: map['imageUrl'] as String? ?? '',
      iconName: map['iconName'] as String? ?? 'restaurant',
    );
  }
}
