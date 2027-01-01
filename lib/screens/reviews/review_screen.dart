import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/food_model.dart';
import '../../models/order_model.dart';
import '../../models/restaurant_model.dart';
import '../../models/review_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/review_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/star_rating_row.dart';

/// Displays customer reviews and allows eligible customers to submit
/// a 1–5 star review with a comment (Phase 8).
///
/// Works for both restaurant-level reviews ([food] == null) and
/// dish-level reviews ([food] != null).
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.restaurant,
    this.food,
    this.initialOrderId,
  });

  final RestaurantModel restaurant;
  final FoodModel? food;
  final String? initialOrderId;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 5;
  String? _selectedOrderId;
  String? _formError;

  String get _foodId => widget.food?.foodId ?? '';

  @override
  void initState() {
    super.initState();
    _selectedOrderId = widget.initialOrderId;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _submitReview(List<OrderModel> eligibleOrders) async {
    if (eligibleOrders.isEmpty) return;

    final chosenOrder = eligibleOrders.firstWhere(
      (order) => order.orderId == _selectedOrderId,
      orElse: () => eligibleOrders.first,
    );

    final auth = context.read<AuthProvider>();
    final reviewProvider = context.read<ReviewProvider>();
    final customerId = auth.user?.userId ?? 'guest_demo';
    final customerName = auth.user?.fullName ?? 'Guest Customer';

    final error = await reviewProvider.submitReview(
      order: chosenOrder,
      customerId: customerId,
      customerName: customerName,
      restaurantId: widget.restaurant.restaurantId,
      foodId: _foodId,
      rating: _selectedRating,
      comment: _commentController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _formError = error);
      return;
    }

    setState(() {
      _formError = null;
      _commentController.clear();
      _selectedRating = 5;
      _selectedOrderId = null;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Thank you! Your review has been submitted.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final reviewProvider = context.watch<ReviewProvider>();
    final textTheme = Theme.of(context).textTheme;

    final customerId = auth.user?.userId ?? 'guest_demo';
    final isFoodTarget = widget.food != null;
    final targetName =
        isFoodTarget ? widget.food!.foodName : widget.restaurant.restaurantName;

    final reviews = isFoodTarget
        ? reviewProvider.reviewsForFood(_foodId)
        : reviewProvider.reviewsForRestaurant(widget.restaurant.restaurantId);

    final averageRating = isFoodTarget
        ? reviewProvider.averageRatingForFood(
            _foodId,
            fallback: widget.food!.rating,
          )
        : reviewProvider.averageRatingForRestaurant(
            widget.restaurant.restaurantId,
            fallback: widget.restaurant.rating,
          );

    final customerOrders = orderProvider.ordersForCustomer(customerId);
    final eligible = reviewProvider.eligibleOrders(
      customerOrders: customerOrders,
      customerId: customerId,
      restaurantId: widget.restaurant.restaurantId,
      foodId: _foodId,
    );

    final alreadyReviewedSome = customerOrders.any(
      (order) =>
          order.restaurantId == widget.restaurant.restaurantId &&
          order.orderStatus.isCompleted &&
          reviewProvider.hasReviewed(
            orderId: order.orderId,
            restaurantId: widget.restaurant.restaurantId,
            foodId: _foodId,
          ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(isFoodTarget ? 'Dish Reviews' : 'Reviews & Ratings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.md,
          AppSizes.sm,
          AppSizes.md,
          AppSizes.xl,
        ),
        children: [
          // Rating summary card
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      averageRating.toStringAsFixed(1),
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          targetName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        StarRatingRow(rating: averageRating, size: 18),
                        const SizedBox(height: 2),
                        Text(
                          reviews.isEmpty
                              ? 'No customer reviews yet'
                              : 'Based on ${reviews.length} '
                                  '${reviews.length == 1 ? 'review' : 'reviews'}',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.lg),

          // Write a review section
          Text('Write a Review', style: textTheme.titleLarge),
          const SizedBox(height: AppSizes.sm),
          if (eligible.isNotEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eligible.length > 1) ...[
                      Text(
                        'Select delivered order',
                        style: textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSizes.xs),
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.xs,
                        children: eligible.map((order) {
                          final activeId =
                              _selectedOrderId ?? eligible.first.orderId;
                          final isSelected = order.orderId == activeId;
                          return ChoiceChip(
                            label: Text(order.orderId),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.textOnPrimary
                                  : AppColors.textPrimary,
                              fontSize: 12,
                            ),
                            onSelected: (_) {
                              setState(() => _selectedOrderId = order.orderId);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSizes.md),
                    ] else ...[
                      Text(
                        'Reviewing delivered order ${eligible.first.orderId}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                    ],
                    Text('Your rating', style: textTheme.titleMedium),
                    const SizedBox(height: AppSizes.xs),
                    StarRatingSelector(
                      selectedRating: _selectedRating,
                      onChanged: (rating) {
                        setState(() => _selectedRating = rating);
                      },
                    ),
                    const SizedBox(height: AppSizes.sm),
                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Your review',
                        hintText: 'Share what you liked about the food and delivery...',
                      ),
                      onChanged: (_) {
                        if (_formError != null) {
                          setState(() => _formError = null);
                        }
                      },
                    ),
                    if (_formError != null) ...[
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        _formError!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSizes.md),
                    CustomButton(
                      label: 'Submit Review',
                      icon: Icons.send_rounded,
                      isLoading: reviewProvider.isSubmitting,
                      onPressed: () => _submitReview(eligible),
                    ),
                  ],
                ),
              ),
            )
          else
            _EligibilityBanner(
              alreadyReviewed: alreadyReviewedSome,
              isFoodTarget: isFoodTarget,
            ),
          const SizedBox(height: AppSizes.lg),

          // Customer reviews list
          Text(
            'Customer Reviews (${reviews.length})',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSizes.sm),
          if (reviews.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.lg),
                child: Column(
                  children: [
                    const Icon(
                      Icons.rate_review_outlined,
                      size: 42,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text('No reviews yet', style: textTheme.titleMedium),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      'Once customers receive their orders, their feedback appears here.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            for (int i = 0; i < reviews.length; i++) ...[
              _ReviewCard(
                review: reviews[i],
                dateLabel: _formatDate(reviews[i].createdAt),
              ),
              if (i != reviews.length - 1)
                const SizedBox(height: AppSizes.sm + 2),
            ],
        ],
      ),
    );
  }
}

class _EligibilityBanner extends StatelessWidget {
  const _EligibilityBanner({
    required this.alreadyReviewed,
    required this.isFoodTarget,
  });

  final bool alreadyReviewed;
  final bool isFoodTarget;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = alreadyReviewed ? AppColors.accent : AppColors.secondary;
    final icon = alreadyReviewed
        ? Icons.verified_rounded
        : Icons.info_outline_rounded;
    final title = alreadyReviewed
        ? 'Thank you for your review!'
        : 'Verified orders only';
    final message = alreadyReviewed
        ? 'You have already reviewed your delivered order(s) here. '
            'Duplicate reviews for the same order are prevented.'
        : isFoodTarget
            ? 'Order and receive this dish to unlock a verified review.'
            : 'Place and receive a delivered order from this restaurant to leave a review.';

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: AppSizes.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.dateLabel,
  });

  final ReviewModel review;
  final String dateLabel;

  String get _initials {
    final parts = review.customerName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'C';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  child: Text(
                    _initials,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(fontSize: 14),
                      ),
                      Text(
                        dateLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StarRatingRow(rating: review.rating.toDouble(), size: 15),
              ],
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              review.comment,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
