import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_config.dart';
import '../core/constants/demo_data.dart';
import '../models/order_model.dart';
import '../models/review_model.dart';
import '../services/database_service.dart';

/// Manages customer reviews and ratings for restaurants and food items.
///
/// Enforces two key business rules:
/// 1. Only **delivered** orders belonging to the customer are eligible.
/// 2. Duplicate reviews for the same `(orderId, restaurantId, foodId)` are blocked.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({
    DatabaseService? databaseService,
    this.persistLocally = true,
    this.seedDemoReviews = true,
  }) : _databaseService = databaseService ?? DatabaseService();

  final DatabaseService _databaseService;
  final bool persistLocally;
  final bool seedDemoReviews;

  final List<ReviewModel> _reviews = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  int _loadVersion = 0;

  List<ReviewModel> get reviews => List.unmodifiable(_reviews);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;

  /// Loads reviews from Firestore or local storage (seeding demo reviews once).
  Future<void> loadReviews() async {
    final requestId = ++_loadVersion;
    _isLoading = true;
    notifyListeners();

    try {
      if (AppConfig.useFirebase) {
        final remote = await _databaseService.getReviews();
        if (requestId != _loadVersion) return;
        _reviews
          ..clear()
          ..addAll(remote);
      } else if (persistLocally) {
        final local = await _loadLocalReviews();
        if (requestId != _loadVersion) return;
        _reviews
          ..clear()
          ..addAll(local.isNotEmpty || !seedDemoReviews
              ? local
              : DemoData.sampleReviews);
      } else if (seedDemoReviews) {
        _reviews
          ..clear()
          ..addAll(DemoData.sampleReviews);
      }
      _reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      if (requestId != _loadVersion) return;
      if (_reviews.isEmpty && seedDemoReviews) {
        _reviews.addAll(DemoData.sampleReviews);
      }
    } finally {
      if (requestId == _loadVersion) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Clears all reviews and ignores any load that is still in progress.
  void clear() {
    _loadVersion++;
    if (_reviews.isEmpty && !_isLoading) return;
    _reviews.clear();
    _isLoading = false;
    notifyListeners();
  }

  /// All reviews tied to [restaurantId] (restaurant & food reviews).
  List<ReviewModel> reviewsForRestaurant(String restaurantId) {
    final list = _reviews
        .where((review) => review.restaurantId == restaurantId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// All reviews tied to a specific [foodId].
  List<ReviewModel> reviewsForFood(String foodId) {
    final list = _reviews.where((review) => review.foodId == foodId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Average rating for [restaurantId], falling back when no reviews exist.
  double averageRatingForRestaurant(
    String restaurantId, {
    double fallback = 0.0,
  }) {
    final list = reviewsForRestaurant(restaurantId);
    if (list.isEmpty) return fallback;
    final total = list.fold<int>(0, (acc, r) => acc + r.rating);
    return total / list.length;
  }

  /// Average rating for [foodId], falling back when no reviews exist.
  double averageRatingForFood(String foodId, {double fallback = 0.0}) {
    final list = reviewsForFood(foodId);
    if (list.isEmpty) return fallback;
    final total = list.fold<int>(0, (acc, r) => acc + r.rating);
    return total / list.length;
  }

  /// True when a review already exists for the exact order + target combo.
  bool hasReviewed({
    required String orderId,
    required String restaurantId,
    String foodId = '',
  }) {
    final normalizedFood = foodId.trim();
    return _reviews.any(
      (review) =>
          review.orderId == orderId &&
          review.restaurantId == restaurantId &&
          review.foodId.trim() == normalizedFood,
    );
  }

  /// Delivered orders for [restaurantId] that have not been reviewed yet.
  List<OrderModel> eligibleOrders({
    required List<OrderModel> customerOrders,
    required String customerId,
    required String restaurantId,
    String foodId = '',
  }) {
    final normalizedFood = foodId.trim();
    return customerOrders.where((order) {
      if (order.customerId != customerId) return false;
      if (order.restaurantId != restaurantId) return false;
      if (!order.orderStatus.isCompleted) return false;
      if (normalizedFood.isNotEmpty) {
        final containsFood =
            order.foodItems.any((item) => item.foodId == normalizedFood);
        if (!containsFood) return false;
      }
      return !hasReviewed(
        orderId: order.orderId,
        restaurantId: restaurantId,
        foodId: normalizedFood,
      );
    }).toList();
  }

  /// Validates eligibility, prevents duplicates, and submits a new review.
  ///
  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> submitReview({
    required OrderModel order,
    required String customerId,
    required String customerName,
    required String restaurantId,
    required int rating,
    required String comment,
    String foodId = '',
  }) async {
    final normalizedFood = foodId.trim();
    final trimmedComment = comment.trim();

    if (rating < 1 || rating > 5) {
      return 'Please select a star rating from 1 to 5.';
    }
    if (trimmedComment.isEmpty) {
      return 'Please write a short comment about your experience.';
    }
    if (order.customerId != customerId) {
      return 'You can only review orders placed from your account.';
    }
    if (order.restaurantId != restaurantId) {
      return 'This order does not belong to the selected restaurant.';
    }
    if (!order.orderStatus.isCompleted) {
      return 'You can only review an order after it has been delivered.';
    }
    if (normalizedFood.isNotEmpty &&
        !order.foodItems.any((item) => item.foodId == normalizedFood)) {
      return 'This delivered order does not include the selected food item.';
    }
    if (hasReviewed(
      orderId: order.orderId,
      restaurantId: restaurantId,
      foodId: normalizedFood,
    )) {
      return 'You have already submitted a review for this order.';
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final review = ReviewModel(
        reviewId: 'REV-${now.millisecondsSinceEpoch}-${Random().nextInt(999)}',
        customerId: customerId,
        customerName:
            customerName.trim().isEmpty ? 'Customer' : customerName.trim(),
        restaurantId: restaurantId,
        foodId: normalizedFood,
        orderId: order.orderId,
        rating: rating,
        comment: trimmedComment,
        createdAt: now,
      );

      if (AppConfig.useFirebase) {
        await _databaseService.createReview(review);
      }

      _reviews.insert(0, review);
      if (persistLocally && !AppConfig.useFirebase) {
        await _saveLocalReviews();
      }
      return null;
    } catch (error) {
      return 'Could not submit review: $error';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<ReviewModel>> _loadLocalReviews() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConfig.localReviewsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map>()
        .map((item) => ReviewModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> _saveLocalReviews() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_reviews.map((review) => review.toMap()).toList());
    await prefs.setString(AppConfig.localReviewsKey, raw);
  }
}
