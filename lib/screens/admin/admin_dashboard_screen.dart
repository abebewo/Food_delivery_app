import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/category_model.dart';
import '../../models/food_model.dart';
import '../../models/order_model.dart';
import '../../models/restaurant_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/review_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/star_rating_row.dart';
import '../profile/profile_screen.dart';

/// Role-guarded dashboard for Restaurant Administrators (Phase 9).
///
/// Tabs:
/// 1. Orders — accept/reject incoming orders and advance kitchen status
/// 2. Menu — add/edit/delete foods, toggle availability, add categories
/// 3. Restaurant — edit name, location, description, fee, ETA, open status
/// 4. Reviews — inspect customer ratings and comments
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String? _selectedRestaurantId;

  RestaurantModel? _activeRestaurant(RestaurantProvider provider) {
    if (provider.restaurants.isEmpty) return null;
    if (_selectedRestaurantId != null) {
      final found = provider.restaurantById(_selectedRestaurantId!);
      if (found != null) return found;
    }
    return provider.restaurants.first;
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfileScreen(showBackButton: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null || user.role != UserRole.restaurantAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restaurant Admin')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 64,
                  color: AppColors.error,
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  'Access Denied',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Only Restaurant Administrator accounts can access this dashboard.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSizes.lg),
                CustomButton(
                  label: 'Go Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final restaurantProvider = context.watch<RestaurantProvider>();
    final restaurant = _activeRestaurant(restaurantProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          actions: [
            IconButton(
              tooltip: 'Profile',
              onPressed: _openProfile,
              icon: const Icon(Icons.person_outline_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Orders'),
              Tab(text: 'Menu'),
              Tab(text: 'Restaurant'),
              Tab(text: 'Reviews'),
            ],
          ),
        ),
        body: restaurant == null
            ? const Center(child: Text('No restaurants loaded yet.'))
            : Column(
                children: [
                  // Restaurant selector header
                  Container(
                    width: double.infinity,
                    color: AppColors.surfaceMuted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.sm,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSizes.sm),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              isDense: true,
                              value: restaurant.restaurantId,
                              items: restaurantProvider.restaurants
                                  .map(
                                    (r) => DropdownMenuItem<String>(
                                      value: r.restaurantId,
                                      child: Text(
                                        r.restaurantName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _selectedRestaurantId = value);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _AdminOrdersTab(restaurant: restaurant),
                        _AdminMenuTab(restaurant: restaurant),
                        _AdminRestaurantInfoTab(restaurant: restaurant),
                        _AdminReviewsTab(restaurant: restaurant),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AdminOrdersTab extends StatelessWidget {
  const _AdminOrdersTab({required this.restaurant});

  final RestaurantModel restaurant;

  Future<void> _updateStatus(
    BuildContext context,
    OrderModel order,
    OrderStatus status,
  ) async {
    await context.read<OrderProvider>().updateOrderStatus(order.orderId, status);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${order.orderId} → ${status.label}'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context
        .watch<OrderProvider>()
        .ordersForRestaurant(restaurant.restaurantId);
    final textTheme = Theme.of(context).textTheme;

    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inbox_outlined,
                size: 56,
                color: AppColors.secondary,
              ),
              const SizedBox(height: AppSizes.md),
              Text('No incoming orders', style: textTheme.titleLarge),
              const SizedBox(height: AppSizes.xs),
              Text(
                'Orders placed for ${restaurant.restaurantName} appear here.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSizes.md),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm + 4),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.orderId,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    _StatusPill(status: order.orderStatus),
                  ],
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  '${order.customerName} • ${order.customerPhone}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${order.totalItemCount} items • ${order.formattedTotal}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                if (order.orderStatus == OrderStatus.orderPlaced)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                          onPressed: () => _updateStatus(
                            context,
                            order,
                            OrderStatus.rejected,
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _updateStatus(
                            context,
                            order,
                            OrderStatus.orderAccepted,
                          ),
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  )
                else if (order.orderStatus == OrderStatus.orderAccepted)
                  CustomButton(
                    label: 'Start Preparing Food',
                    icon: Icons.soup_kitchen_rounded,
                    onPressed: () => _updateStatus(
                      context,
                      order,
                      OrderStatus.preparingFood,
                    ),
                  )
                else if (order.orderStatus == OrderStatus.preparingFood)
                  CustomButton(
                    label: 'Mark Ready for Pickup',
                    icon: Icons.inventory_2_outlined,
                    onPressed: () => _updateStatus(
                      context,
                      order,
                      OrderStatus.readyForPickup,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminMenuTab extends StatelessWidget {
  const _AdminMenuTab({required this.restaurant});

  final RestaurantModel restaurant;

  Future<void> _showFoodDialog(
    BuildContext context, {
    FoodModel? existing,
  }) async {
    final provider = context.read<RestaurantProvider>();
    final nameController =
        TextEditingController(text: existing?.foodName ?? '');
    final descController =
        TextEditingController(text: existing?.description ?? '');
    final priceController = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(2) : '',
    );
    var selectedCategoryId = existing?.categoryId ??
        (provider.categories.isNotEmpty
            ? provider.categories.first.categoryId
            : 'cat_lunch');
    var isAvailable = existing?.isAvailable ?? true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Food Item' : 'Edit Food Item'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Food name'),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    TextField(
                      controller: priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Price (\$)'),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: provider.categories
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c.categoryId,
                              child: Text(c.categoryName),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() => selectedCategoryId = value);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available'),
                      value: isAvailable,
                      onChanged: (value) {
                        setDialogState(() => isAvailable = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final price = double.tryParse(priceController.text.trim());
                    if (name.isEmpty || price == null || price < 0) return;

                    final food = FoodModel(
                      foodId: existing?.foodId ??
                          'food_${DateTime.now().millisecondsSinceEpoch}',
                      restaurantId: restaurant.restaurantId,
                      categoryId: selectedCategoryId,
                      foodName: name,
                      description: descController.text.trim(),
                      price: price,
                      imageUrl: existing?.imageUrl ?? '',
                      rating: existing?.rating ?? 4.5,
                      isAvailable: isAvailable,
                      isRecommended: existing?.isRecommended ?? false,
                    );

                    if (existing == null) {
                      await provider.addFood(food);
                    } else {
                      await provider.updateFood(food);
                    }
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descController.dispose();
    priceController.dispose();
  }

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final provider = context.read<RestaurantProvider>();
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Food Category'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Category name',
              hintText: 'e.g. Seafood',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                await provider.addCategory(
                  CategoryModel(
                    categoryId:
                        'cat_${DateTime.now().millisecondsSinceEpoch}',
                    categoryName: name,
                  ),
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, FoodModel food) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete food item?'),
          content: Text('Remove "${food.foodName}" from the menu?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<RestaurantProvider>().deleteFood(food.foodId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantProvider>();
    final items = provider.foodsForRestaurant(restaurant.restaurantId);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(AppSizes.md),
      children: [
        Row(
          children: [
            Expanded(
              child: CustomButton(
                label: 'Add Food',
                icon: Icons.add_rounded,
                onPressed: () => _showFoodDialog(context),
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            Expanded(
              child: CustomButton(
                label: 'Add Category',
                isOutlined: true,
                icon: Icons.category_outlined,
                onPressed: () => _showAddCategoryDialog(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        if (items.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.lg),
              child: Text(
                'No menu items yet. Tap "Add Food" to create your first dish.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (final food in items)
            Card(
              margin: const EdgeInsets.only(bottom: AppSizes.sm + 2),
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.md - 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food.foodName,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          food.formattedPrice,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      provider.categoryNameById(food.categoryId),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Row(
                      children: [
                        Text(
                          food.isAvailable ? 'Available' : 'Unavailable',
                          style: textTheme.bodySmall?.copyWith(
                            color: food.isAvailable
                                ? AppColors.accent
                                : AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: food.isAvailable,
                          onChanged: (_) =>
                              provider.toggleFoodAvailability(food.foodId),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Edit food',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showFoodDialog(context, existing: food),
                        ),
                        IconButton(
                          tooltip: 'Delete food',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                          onPressed: () => _confirmDelete(context, food),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _AdminRestaurantInfoTab extends StatefulWidget {
  const _AdminRestaurantInfoTab({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  State<_AdminRestaurantInfoTab> createState() =>
      _AdminRestaurantInfoTabState();
}

class _AdminRestaurantInfoTabState extends State<_AdminRestaurantInfoTab> {
  late TextEditingController _nameController;
  late TextEditingController _locationController;
  late TextEditingController _descController;
  late TextEditingController _feeController;
  late TextEditingController _etaController;
  late bool _isOpen;

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant _AdminRestaurantInfoTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant.restaurantId != widget.restaurant.restaurantId) {
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    _nameController =
        TextEditingController(text: widget.restaurant.restaurantName);
    _locationController =
        TextEditingController(text: widget.restaurant.location);
    _descController =
        TextEditingController(text: widget.restaurant.description);
    _feeController = TextEditingController(
      text: widget.restaurant.deliveryFee.toStringAsFixed(2),
    );
    _etaController =
        TextEditingController(text: widget.restaurant.estimatedDeliveryTime);
    _isOpen = widget.restaurant.isOpen;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descController.dispose();
    _feeController.dispose();
    _etaController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final updated = RestaurantModel(
      restaurantId: widget.restaurant.restaurantId,
      restaurantName: name,
      description: _descController.text.trim(),
      imageUrl: widget.restaurant.imageUrl,
      location: _locationController.text.trim(),
      categories: widget.restaurant.categories,
      rating: widget.restaurant.rating,
      reviewCount: widget.restaurant.reviewCount,
      deliveryFee: double.tryParse(_feeController.text.trim()) ??
          widget.restaurant.deliveryFee,
      estimatedDeliveryTime: _etaController.text.trim(),
      isOpen: _isOpen,
      isPopular: widget.restaurant.isPopular,
    );

    await context.read<RestaurantProvider>().updateRestaurant(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Restaurant details updated.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.md),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration:
                      const InputDecoration(labelText: 'Restaurant name'),
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: _locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: _feeController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Delivery fee (\$)'),
                ),
                const SizedBox(height: AppSizes.md),
                TextField(
                  controller: _etaController,
                  decoration: const InputDecoration(
                    labelText: 'Estimated delivery time',
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isOpen ? 'Open for orders' : 'Closed'),
                  value: _isOpen,
                  onChanged: (value) => setState(() => _isOpen = value),
                ),
                const SizedBox(height: AppSizes.md),
                CustomButton(
                  label: 'Save Restaurant Info',
                  icon: Icons.save_outlined,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminReviewsTab extends StatelessWidget {
  const _AdminReviewsTab({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final reviewProvider = context.watch<ReviewProvider>();
    final reviews = reviewProvider.reviewsForRestaurant(restaurant.restaurantId);
    final avg = reviewProvider.averageRatingForRestaurant(
      restaurant.restaurantId,
      fallback: restaurant.rating,
    );
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(AppSizes.md),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Row(
              children: [
                Text(
                  avg.toStringAsFixed(1),
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StarRatingRow(rating: avg, size: 18),
                    Text(
                      '${reviews.length} customer '
                      '${reviews.length == 1 ? 'review' : 'reviews'}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        if (reviews.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.lg),
              child: Text(
                'No customer reviews yet for this restaurant.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (final review in reviews)
            Card(
              margin: const EdgeInsets.only(bottom: AppSizes.sm + 2),
              child: ListTile(
                title: Row(
                  children: [
                    Expanded(child: Text(review.customerName)),
                    StarRatingRow(rating: review.rating.toDouble(), size: 14),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: AppSizes.xs),
                  child: Text(review.comment),
                ),
              ),
            ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = status.isRejected
        ? AppColors.error
        : status.isCompleted
            ? AppColors.accent
            : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm + 2,
        vertical: AppSizes.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
