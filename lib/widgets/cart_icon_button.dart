import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../providers/cart_provider.dart';
import '../screens/cart/cart_screen.dart';

/// Reusable shopping cart button with a live item-count badge.
///
/// Tapping opens [CartScreen] from anywhere in the app.
class CartIconButton extends StatelessWidget {
  const CartIconButton({
    super.key,
    this.outlined = false,
  });

  /// When `true`, renders inside a white rounded square/circle button
  /// (useful on Home header or over SliverAppBar hero banners).
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final itemCount = context.watch<CartProvider>().totalItemCount;

    final iconWidget = Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(
          Icons.shopping_cart_outlined,
          color: AppColors.secondary,
        ),
        if (itemCount > 0)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                itemCount > 99 ? '99+' : '$itemCount',
                style: const TextStyle(
                  color: AppColors.textOnPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
            ),
          ),
      ],
    );

    void openCart() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CartScreen()),
      );
    }

    if (outlined) {
      return Material(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          onTap: openCart,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: iconWidget,
          ),
        ),
      );
    }

    return IconButton(
      tooltip: 'Shopping cart',
      onPressed: openCart,
      icon: iconWidget,
    );
  }
}
