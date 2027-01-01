import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a customer review for a restaurant or a specific food item.
///
/// Matches the Firestore `reviews` collection:
/// - reviewId
/// - customerId
/// - restaurantId
/// - foodId (empty string for restaurant-level reviews)
/// - orderId
/// - rating (1–5)
/// - comment
/// - createdAt
class ReviewModel {
  const ReviewModel({
    required this.reviewId,
    required this.customerId,
    required this.customerName,
    required this.restaurantId,
    required this.orderId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.foodId = '',
  });

  final String reviewId;
  final String customerId;
  final String customerName;
  final String restaurantId;
  final String foodId;
  final String orderId;
  final int rating; // 1 to 5
  final String comment;
  final DateTime createdAt;

  bool get isRestaurantReview => foodId.trim().isEmpty;
  bool get isFoodReview => foodId.trim().isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'reviewId': reviewId,
      'customerId': customerId,
      'customerName': customerName,
      'restaurantId': restaurantId,
      'foodId': foodId,
      'orderId': orderId,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ReviewModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawDate = map['createdAt'];
    DateTime parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return ReviewModel(
      reviewId: (map['reviewId'] as String?)?.isNotEmpty == true
          ? map['reviewId'] as String
          : (documentId ?? ''),
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? 'Customer',
      restaurantId: map['restaurantId'] as String? ?? '',
      foodId: map['foodId'] as String? ?? '',
      orderId: map['orderId'] as String? ?? '',
      rating: ((map['rating'] as num?)?.toInt() ?? 5).clamp(1, 5),
      comment: map['comment'] as String? ?? '',
      createdAt: parsedDate,
    );
  }
}
