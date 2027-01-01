import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/demo_data.dart';
import '../../core/utils/validators.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'order_confirmation_screen.dart';

/// Checkout screen for confirming customer details, address, payment method,
/// and placing an order (Phase 6).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  final TextEditingController _notesController = TextEditingController();

  PaymentMethod _selectedPayment = PaymentMethod.cashOnDelivery;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _nameController = TextEditingController(text: auth.user?.fullName ?? '');
    _phoneController = TextEditingController(text: auth.user?.phone ?? '');
    _addressController =
        TextEditingController(text: auth.defaultAddressText ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = context.read<CartProvider>();
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Your cart is empty. Add food before placing an order.'),
          ),
        );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final orderProvider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final address = _addressController.text.trim();
    if (auth.user != null) {
      await auth.setDefaultDeliveryAddress(address);
    }

    final order = await orderProvider.placeOrder(
      customerId: auth.user?.userId ?? 'guest_demo',
      customerName: _nameController.text.trim(),
      customerPhone: _phoneController.text.trim(),
      restaurantId: cart.restaurantId ?? '',
      restaurantName: cart.restaurantName ?? 'FoodExpress Partner',
      cartItems: cart.items,
      deliveryAddress: address,
      subtotal: cart.subtotal,
      deliveryFee: cart.deliveryFee,
      paymentMethod: _selectedPayment,
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;

    if (order == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              orderProvider.errorMessage ?? 'Could not place order. Try again.',
            ),
          ),
        );
      return;
    }

    cart.clearCart();
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(order: order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final textTheme = Theme.of(context).textTheme;

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  size: 64,
                  color: AppColors.secondary,
                ),
                const SizedBox(height: AppSizes.md),
                Text('Your cart is empty', style: textTheme.titleLarge),
                const SizedBox(height: AppSizes.xs),
                Text(
                  'Add at least one food item to proceed with checkout.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSizes.lg),
                CustomButton(
                  label: 'Go Back',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.md,
            AppSizes.sm,
            AppSizes.md,
            AppSizes.xl,
          ),
          children: [
            // Customer & delivery info
            Text('Delivery Details', style: textTheme.titleLarge),
            const SizedBox(height: AppSizes.sm),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomTextField(
                      label: 'Full name',
                      controller: _nameController,
                      prefixIcon: Icons.person_outline_rounded,
                      textInputAction: TextInputAction.next,
                      validator: (value) => Validators.requiredField(
                        value,
                        fieldName: 'Full name',
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Phone number',
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Delivery address',
                      hint: 'Street, building, or neighborhood',
                      controller: _addressController,
                      prefixIcon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (value) => Validators.requiredField(
                        value,
                        fieldName: 'Delivery address',
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Wrap(
                      spacing: AppSizes.xs + 2,
                      runSpacing: AppSizes.xs,
                      children: DemoData.suggestedLocations
                          .take(4)
                          .map((location) {
                        return ActionChip(
                          label: Text(
                            location,
                            style: textTheme.labelSmall,
                          ),
                          onPressed: () {
                            _addressController.text = location;
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Delivery notes (optional)',
                      hint: 'e.g. Call when you reach the gate',
                      controller: _notesController,
                      prefixIcon: Icons.notes_rounded,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.lg),

            // Payment method selector
            Text('Payment Method', style: textTheme.titleLarge),
            const SizedBox(height: AppSizes.sm),
            for (final method in PaymentMethod.values) ...[
              _PaymentOptionCard(
                method: method,
                isSelected: _selectedPayment == method,
                onTap: () => setState(() => _selectedPayment = method),
              ),
              const SizedBox(height: AppSizes.sm),
            ],
            const SizedBox(height: AppSizes.md),

            // Selected items summary
            Text('Selected Items', style: textTheme.titleLarge),
            const SizedBox(height: AppSizes.sm),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSizes.xs + 2),
                        Expanded(
                          child: Text(
                            cart.restaurantName ?? 'Restaurant',
                            style: textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                      child: Divider(),
                    ),
                    for (final item in cart.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSizes.xs,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.quantity}×',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: AppSizes.sm),
                            Expanded(
                              child: Text(
                                item.food.foodName,
                                style: textTheme.bodyLarge,
                              ),
                            ),
                            const SizedBox(width: AppSizes.sm),
                            Text(
                              item.formattedLineTotal,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                      child: Divider(),
                    ),
                    _CheckoutSummaryRow(
                      label: 'Subtotal',
                      value: cart.formattedSubtotal,
                    ),
                    const SizedBox(height: AppSizes.xs + 2),
                    _CheckoutSummaryRow(
                      label: 'Delivery Fee',
                      value: cart.formattedDeliveryFee,
                      valueColor: cart.deliveryFee <= 0
                          ? AppColors.accent
                          : AppColors.textPrimary,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.sm),
                      child: Divider(),
                    ),
                    _CheckoutSummaryRow(
                      label: 'Total Amount',
                      value: cart.formattedTotal,
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.md,
            AppSizes.sm + 4,
            AppSizes.md,
            AppSizes.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: CustomButton(
            label: orderProvider.isPlacingOrder
                ? (_selectedPayment == PaymentMethod.simulatedOnline
                    ? 'Processing Payment...'
                    : 'Placing Order...')
                : 'Place Order • ${cart.formattedTotal}',
            icon: Icons.check_circle_outline_rounded,
            isLoading: orderProvider.isPlacingOrder,
            onPressed: _placeOrder,
          ),
        ),
      ),
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  const _PaymentOptionCard({
    required this.method,
    required this.isSelected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final icon = method == PaymentMethod.cashOnDelivery
        ? Icons.payments_outlined
        : Icons.credit_card_rounded;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.8 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? AppColors.primary : AppColors.secondary,
                ),
              ),
              const SizedBox(width: AppSizes.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(method.label, style: textTheme.titleMedium),
                    Text(
                      method.description,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color:
                    isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutSummaryRow extends StatelessWidget {
  const _CheckoutSummaryRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          label,
          style: isTotal
              ? textTheme.titleLarge
              : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: isTotal
              ? textTheme.titleLarge?.copyWith(color: AppColors.primary)
              : textTheme.bodyLarge?.copyWith(
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}
