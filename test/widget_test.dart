import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:food_delivery_app/core/constants/app_strings.dart';
import 'package:food_delivery_app/core/constants/demo_data.dart';
import 'package:food_delivery_app/core/theme/app_theme.dart';
import 'package:food_delivery_app/models/delivery_model.dart';
import 'package:food_delivery_app/models/food_model.dart';
import 'package:food_delivery_app/models/order_model.dart';
import 'package:food_delivery_app/providers/auth_provider.dart';
import 'package:food_delivery_app/providers/cart_provider.dart';
import 'package:food_delivery_app/providers/delivery_provider.dart';
import 'package:food_delivery_app/providers/order_provider.dart';
import 'package:food_delivery_app/providers/restaurant_provider.dart';
import 'package:food_delivery_app/providers/review_provider.dart';
import 'package:food_delivery_app/screens/admin/admin_dashboard_screen.dart';
import 'package:food_delivery_app/screens/auth/welcome_screen.dart';
import 'package:food_delivery_app/screens/cart/cart_screen.dart';
import 'package:food_delivery_app/screens/checkout/checkout_screen.dart';
import 'package:food_delivery_app/screens/delivery/delivery_dashboard_screen.dart';
import 'package:food_delivery_app/screens/food/category_foods_screen.dart';
import 'package:food_delivery_app/screens/food/food_detail_screen.dart';
import 'package:food_delivery_app/screens/home/home_shell.dart';
import 'package:food_delivery_app/screens/orders/order_history_screen.dart';
import 'package:food_delivery_app/screens/orders/order_tracking_screen.dart';
import 'package:food_delivery_app/screens/restaurants/restaurant_detail_screen.dart';
import 'package:food_delivery_app/screens/reviews/review_screen.dart';

Widget _wrapWithProviders({
  required RestaurantProvider restaurantProvider,
  CartProvider? cartProvider,
  OrderProvider? orderProvider,
  ReviewProvider? reviewProvider,
  DeliveryProvider? deliveryProvider,
  required Widget home,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider.value(value: restaurantProvider),
      ChangeNotifierProvider.value(
        value: cartProvider ?? CartProvider(persistLocally: false),
      ),
      ChangeNotifierProvider.value(
        value: orderProvider ??
            OrderProvider(
              persistLocally: false,
              simulatedPaymentDelay: Duration.zero,
            ),
      ),
      ChangeNotifierProvider.value(
        value: reviewProvider ??
            ReviewProvider(persistLocally: false, seedDemoReviews: false),
      ),
      ChangeNotifierProvider.value(
        value: deliveryProvider ?? DeliveryProvider(persistLocally: false),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: home,
    ),
  );
}

void main() {
  testWidgets('Welcome screen shows login and get started actions',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const WelcomeScreen(),
        ),
      ),
    );

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.getStarted), findsOneWidget);
    expect(find.text(AppStrings.login), findsOneWidget);
  });

  group('RestaurantProvider (Phase 3)', () {
    test('loads demo categories and restaurants', () async {
      final provider = RestaurantProvider();
      await provider.loadData();

      expect(provider.categories.length, 9);
      expect(provider.restaurants.isNotEmpty, isTrue);
      expect(provider.popularRestaurants.isNotEmpty, isTrue);
    });

    test('filters by category and searches by name', () async {
      final provider = RestaurantProvider();
      await provider.loadData();

      provider.applyCategoryFilter('Pizza');
      expect(provider.filteredRestaurants.isNotEmpty, isTrue);
      expect(
        provider.filteredRestaurants.every((r) => r.matchesCategory('Pizza')),
        isTrue,
      );

      provider.clearFilters();
      provider.setSearchQuery('Habesha');
      expect(provider.filteredRestaurants.length, 1);
      expect(
        provider.filteredRestaurants.first.restaurantName,
        'Habesha Spice Kitchen',
      );
    });

    test('sorts restaurants by highest rating', () async {
      final provider = RestaurantProvider();
      await provider.loadData();

      provider.setSortOption(RestaurantSortOption.rating);
      final ratings =
          provider.filteredRestaurants.map((r) => r.rating).toList();
      for (var i = 0; i < ratings.length - 1; i++) {
        expect(ratings[i], greaterThanOrEqualTo(ratings[i + 1]));
      }
    });
  });

  testWidgets('HomeShell navigates between Home, Restaurants, and Favorites',
      (WidgetTester tester) async {
    final restaurantProvider = RestaurantProvider();
    await restaurantProvider.loadData();

    await tester.pumpWidget(
      _wrapWithProviders(
        restaurantProvider: restaurantProvider,
        home: const HomeShell(),
      ),
    );
    await tester.pumpAndSettle();

    // Home screen content
    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text('Food Categories'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Popular Restaurants'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Popular Restaurants'), findsOneWidget);

    // Tap Restaurants tab
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Restaurants'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('8 restaurants'), findsOneWidget);

    // Filter by Pizza chip
    final pizzaChip = find.widgetWithText(ChoiceChip, 'Pizza');
    await tester.ensureVisible(pizzaChip);
    await tester.tap(pizzaChip);
    await tester.pumpAndSettle();

    expect(find.text('1 restaurant'), findsOneWidget);
    expect(find.text('Roma Woodfire Pizza'), findsOneWidget);

    // Tap Favorites tab (empty state)
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Favorites'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No favorites yet'), findsOneWidget);
  });

  group('Phase 4 — Food categories & details', () {
    test('loads foods and filters by category and restaurant', () async {
      final provider = RestaurantProvider();
      await provider.loadData();

      expect(provider.foods.length, 18);
      expect(provider.recommendedFoods.isNotEmpty, isTrue);

      final pizzaFoods = provider.foodsForCategory('cat_pizza');
      expect(pizzaFoods.length, 2);
      expect(pizzaFoods.every((f) => f.categoryId == 'cat_pizza'), isTrue);

      final habeshaMenu = provider.foodsForRestaurant('rest_habesha_kitchen');
      expect(habeshaMenu.length, 3);
    });

    testWidgets('CategoryFoodsScreen displays items and filters available only',
        (WidgetTester tester) async {
      final provider = RestaurantProvider();
      await provider.loadData();
      final dinnerCategory = provider.categoryById('cat_dinner')!;

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: provider,
          home: CategoryFoodsScreen(initialCategory: dinnerCategory),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 items'), findsOneWidget);
      expect(find.text('House Kitfo Combo'), findsOneWidget);
      expect(find.text('Smoky Flame Wings (8 pcs)'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, 'Available only'));
      await tester.pumpAndSettle();

      expect(find.text('1 item'), findsOneWidget);
      expect(find.text('Smoky Flame Wings (8 pcs)'), findsOneWidget);
      expect(find.text('House Kitfo Combo'), findsNothing);
    });

    testWidgets('FoodDetailScreen updates quantity and adds to cart',
        (WidgetTester tester) async {
      final provider = RestaurantProvider();
      await provider.loadData();
      final cart = CartProvider(persistLocally: false);
      final margherita = DemoData.foods.firstWhere(
        (food) => food.foodId == 'food_margherita',
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: provider,
          cartProvider: cart,
          home: FoodDetailScreen(food: margherita),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add to Cart • \$12.50'), findsOneWidget);

      final addIcon = find.byTooltip('Increase quantity');
      await tester.scrollUntilVisible(
        addIcon,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(addIcon);
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);
      expect(find.text('Add to Cart • \$25.00'), findsOneWidget);

      await tester.tap(find.text('Add to Cart • \$25.00'));
      await tester.pumpAndSettle();

      expect(cart.totalItemCount, 2);
      expect(cart.subtotal, 25.00);
      expect(find.text('Added 2 × Margherita Woodfire Pizza to cart.'),
          findsOneWidget);
    });

    testWidgets('FoodDetailScreen disables Add to Cart when unavailable',
        (WidgetTester tester) async {
      final provider = RestaurantProvider();
      await provider.loadData();
      final unavailableFood = DemoData.foods.firstWhere(
        (food) => !food.isAvailable,
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: provider,
          home: FoodDetailScreen(food: unavailableFood),
        ),
      );
      await tester.pumpAndSettle();

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('RestaurantDetailScreen renders live menu items',
        (WidgetTester tester) async {
      final provider = RestaurantProvider();
      await provider.loadData();
      final roma = provider.restaurantById('rest_roma_woodfire')!;

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: provider,
          home: RestaurantDetailScreen(restaurant: roma),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Margherita Woodfire Pizza'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Margherita Woodfire Pizza'), findsOneWidget);
    });
  });

  group('Phase 5 — Shopping Cart', () {
    test('calculates subtotal, delivery fee, and total accurately', () {
      final cart = CartProvider(persistLocally: false);
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      final pepperoni = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_pepperoni',
      );

      cart.addItem(food: margherita, restaurant: roma, quantity: 2);
      cart.addItem(food: pepperoni, restaurant: roma, quantity: 1);

      // (12.50 * 2) + (15.00 * 1) = 40.00; deliveryFee = 2.00; total = 42.00
      expect(cart.totalItemCount, 3);
      expect(cart.subtotal, 40.00);
      expect(cart.deliveryFee, 2.00);
      expect(cart.total, 42.00);

      cart.decrementQuantity(pepperoni.foodId);
      expect(cart.totalItemCount, 2);
      expect(cart.subtotal, 25.00);
      expect(cart.total, 27.00);

      cart.clearCart();
      expect(cart.isEmpty, isTrue);
      expect(cart.total, 0.0);
    });

    test('detects cross-restaurant conflict and supports replace', () {
      final cart = CartProvider(persistLocally: false);
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final habesha = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_habesha_kitchen',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      final doroWat = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_doro_wat',
      );

      expect(cart.addItem(food: margherita, restaurant: roma), isTrue);
      expect(cart.isFromOtherRestaurant(habesha.restaurantId), isTrue);
      expect(cart.addItem(food: doroWat, restaurant: habesha), isFalse);

      // Replace existing cart with new restaurant
      expect(
        cart.addItem(
          food: doroWat,
          restaurant: habesha,
          replaceExisting: true,
        ),
        isTrue,
      );
      expect(cart.restaurantId, habesha.restaurantId);
      expect(cart.items.length, 1);
      expect(cart.items.first.food.foodId, doroWat.foodId);
    });

    test('persists cart items in SharedPreferences across reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final cart = CartProvider();
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );

      cart.addItem(food: margherita, restaurant: roma, quantity: 2);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final reloaded = CartProvider();
      await reloaded.loadCart();
      expect(reloaded.totalItemCount, 2);
      expect(reloaded.restaurantName, 'Roma Woodfire Pizza');
      expect(reloaded.total, 27.00);
    });

    testWidgets('CartScreen shows empty state and updates totals live',
        (WidgetTester tester) async {
      final provider = RestaurantProvider();
      await provider.loadData();
      final cart = CartProvider(persistLocally: false);

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: provider,
          cartProvider: cart,
          home: const CartScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Empty state prevents checkout
      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.textContaining('Proceed to Checkout'), findsNothing);

      // Add an item and watch CartScreen rebuild automatically
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);
      await tester.pumpAndSettle();

      expect(find.text('Margherita Woodfire Pizza'), findsOneWidget);
      expect(find.text('Proceed to Checkout • \$14.50'), findsOneWidget);

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pumpAndSettle();

      expect(find.text('Proceed to Checkout • \$27.00'), findsOneWidget);
    });
  });

  group('Phase 6 — Checkout & Order Placement', () {
    test('places order with unique ID and proper payment status', () async {
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 2);

      final codOrder = await orderProvider.placeOrder(
        customerId: 'user_1',
        customerName: 'Abebe Bekele',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      );

      expect(codOrder, isNotNull);
      expect(codOrder!.orderId, startsWith('ORD-'));
      expect(codOrder.totalAmount, 27.00);
      expect(codOrder.paymentStatus, PaymentStatus.pending);
      expect(codOrder.orderStatus, OrderStatus.orderPlaced);

      final onlineOrder = await orderProvider.placeOrder(
        customerId: 'user_1',
        customerName: 'Abebe Bekele',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Kazanchis, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.simulatedOnline,
      );

      expect(onlineOrder, isNotNull);
      expect(onlineOrder!.paymentStatus, PaymentStatus.paid);
      expect(onlineOrder.orderId, isNot(codOrder.orderId));
      expect(orderProvider.orders.length, 2);
    });

    test('persists placed orders locally across reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final placed = await orderProvider.placeOrder(
        customerId: 'user_1',
        customerName: 'Abebe Bekele',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.simulatedOnline,
      );

      final reloaded = OrderProvider(simulatedPaymentDelay: Duration.zero);
      await reloaded.loadOrders(customerId: 'user_1');
      expect(reloaded.orders.length, 1);
      expect(reloaded.orders.first.orderId, placed!.orderId);
      expect(reloaded.orders.first.paymentStatus, PaymentStatus.paid);
    });

    testWidgets('CheckoutScreen validates fields, clears cart, and confirms',
        (WidgetTester tester) async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 2);

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          cartProvider: cart,
          orderProvider: orderProvider,
          home: const CheckoutScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Submitting empty fields triggers validators
      await tester.tap(find.text('Place Order • \$27.00'));
      await tester.pumpAndSettle();
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Phone number is required'), findsOneWidget);
      expect(find.text('Delivery address is required'), findsOneWidget);

      // Fill valid customer info and place order with Simulated Online Payment
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'),
        'Abebe Bekele',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'),
        '0911223344',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Delivery address'),
        'Bole, Addis Ababa',
      );

      final onlineOption = find.text('Simulated Online Payment');
      await tester.scrollUntilVisible(
        onlineOption,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(onlineOption);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Place Order • \$27.00'));
      await tester.pumpAndSettle();

      expect(cart.isEmpty, isTrue);
      expect(orderProvider.orders.length, 1);
      expect(find.text('Order Confirmed!'), findsOneWidget);
      expect(find.text('Simulated Online Payment (Paid)'), findsOneWidget);
    });
  });

  group('Phase 7 — Order Tracking', () {
    test('separates active vs previous orders across all 6 statuses', () async {
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final order = (await orderProvider.placeOrder(
        customerId: 'guest_demo',
        customerName: 'Abebe',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      ))!;

      expect(orderProvider.activeOrdersForCustomer('guest_demo').length, 1);
      expect(orderProvider.pastOrdersForCustomer('guest_demo'), isEmpty);

      // Step through remaining 5 transitions to Delivered
      for (var i = 0; i < 5; i++) {
        await orderProvider.advanceOrderStatus(order.orderId);
      }

      expect(
        orderProvider.orderById(order.orderId)!.orderStatus,
        OrderStatus.delivered,
      );
      expect(orderProvider.activeOrdersForCustomer('guest_demo'), isEmpty);
      expect(orderProvider.pastOrdersForCustomer('guest_demo').length, 1);
    });

    testWidgets('OrderHistoryScreen displays active order and opens tracking',
        (WidgetTester tester) async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      await orderProvider.placeOrder(
        customerId: 'guest_demo',
        customerName: 'Abebe',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          cartProvider: cart,
          orderProvider: orderProvider,
          home: OrderHistoryScreen(onBrowseRestaurants: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Roma Woodfire Pizza'), findsOneWidget);
      expect(find.text('Order Placed'), findsOneWidget);

      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('No previous orders yet'), findsOneWidget);
    });

    testWidgets('OrderTrackingScreen shows 6 steps and advances demo status',
        (WidgetTester tester) async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final order = (await orderProvider.placeOrder(
        customerId: 'guest_demo',
        customerName: 'Abebe',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      ))!;

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          cartProvider: cart,
          orderProvider: orderProvider,
          home: OrderTrackingScreen(orderId: order.orderId),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Step 1 of 6 • Roma Woodfire Pizza'), findsOneWidget);

      final advanceButton = find.text('Advance Status (Demo)');
      await tester.scrollUntilVisible(
        advanceButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(advanceButton);
      await tester.pumpAndSettle();

      expect(
        orderProvider.orderById(order.orderId)!.orderStatus,
        OrderStatus.orderAccepted,
      );
      await tester.scrollUntilVisible(
        find.text('Step 2 of 6 • Roma Woodfire Pizza'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Step 2 of 6 • Roma Woodfire Pizza'), findsOneWidget);
    });
  });

  group('Phase 8 — Customer Reviews & Ratings', () {
    test('enforces delivered-order eligibility and blocks duplicates',
        () async {
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final reviewProvider = ReviewProvider(
        persistLocally: false,
        seedDemoReviews: false,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final order = (await orderProvider.placeOrder(
        customerId: 'guest_demo',
        customerName: 'Abebe',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      ))!;

      // Not delivered yet -> blocked
      final earlyError = await reviewProvider.submitReview(
        order: order,
        customerId: 'guest_demo',
        customerName: 'Abebe',
        restaurantId: roma.restaurantId,
        rating: 5,
        comment: 'Too early!',
      );
      expect(earlyError, isNotNull);

      // Mark delivered -> allowed
      await orderProvider.updateOrderStatus(order.orderId, OrderStatus.delivered);
      final deliveredOrder = orderProvider.orderById(order.orderId)!;

      final firstError = await reviewProvider.submitReview(
        order: deliveredOrder,
        customerId: 'guest_demo',
        customerName: 'Abebe',
        restaurantId: roma.restaurantId,
        rating: 4,
        comment: 'Delicious crispy pizza!',
      );
      expect(firstError, isNull);
      expect(
        reviewProvider.averageRatingForRestaurant(roma.restaurantId),
        4.0,
      );

      // Duplicate for same order & target -> blocked
      final duplicateError = await reviewProvider.submitReview(
        order: deliveredOrder,
        customerId: 'guest_demo',
        customerName: 'Abebe',
        restaurantId: roma.restaurantId,
        rating: 5,
        comment: 'Trying again!',
      );
      expect(duplicateError, isNotNull);

      // Dish review for the food inside that order -> allowed once
      final dishError = await reviewProvider.submitReview(
        order: deliveredOrder,
        customerId: 'guest_demo',
        customerName: 'Abebe',
        restaurantId: roma.restaurantId,
        foodId: margherita.foodId,
        rating: 5,
        comment: 'Best margherita!',
      );
      expect(dishError, isNull);
      expect(
        reviewProvider.averageRatingForRestaurant(roma.restaurantId),
        4.5,
      );
    });

    testWidgets('ReviewScreen lets delivered customer submit and locks form',
        (WidgetTester tester) async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();
      final cart = CartProvider(persistLocally: false);
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final reviewProvider = ReviewProvider(
        persistLocally: false,
        seedDemoReviews: false,
      );
      final roma = DemoData.restaurants.firstWhere(
        (r) => r.restaurantId == 'rest_roma_woodfire',
      );
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final order = (await orderProvider.placeOrder(
        customerId: 'guest_demo',
        customerName: 'Abebe',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      ))!;
      await orderProvider.updateOrderStatus(order.orderId, OrderStatus.delivered);

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          cartProvider: cart,
          orderProvider: orderProvider,
          reviewProvider: reviewProvider,
          home: ReviewScreen(restaurant: roma),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('4 stars'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Your review'),
        'Great crust and fast service!',
      );
      await tester.tap(find.text('Submit Review'));
      await tester.pumpAndSettle();

      expect(find.text('Great crust and fast service!'), findsOneWidget);
      expect(find.text('Thank you for your review!'), findsOneWidget);
      expect(find.text('Customer Reviews (1)'), findsOneWidget);
    });
  });

  group('Phase 9 — Admin & Delivery Dashboards', () {
    testWidgets('blocks unauthorized access to Admin & Delivery dashboards',
        (WidgetTester tester) async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          home: const AdminDashboardScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Access Denied'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithProviders(
          restaurantProvider: restaurantProvider,
          home: const DeliveryDashboardScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Access Denied'), findsOneWidget);
    });

    test('admin manages foods and delivery person completes assignment',
        () async {
      final restaurantProvider = RestaurantProvider();
      await restaurantProvider.loadData();
      final orderProvider = OrderProvider(
        persistLocally: false,
        simulatedPaymentDelay: Duration.zero,
      );
      final deliveryProvider = DeliveryProvider(persistLocally: false);

      // Admin adds & toggles food item
      const newFood = FoodModel(
        foodId: 'food_admin_test',
        restaurantId: 'rest_roma_woodfire',
        categoryId: 'cat_pizza',
        foodName: 'Truffle Mushroom Pizza',
        description: 'Stone-baked white pizza with wild mushrooms.',
        price: 16.50,
      );
      await restaurantProvider.addFood(newFood);
      expect(
        restaurantProvider
            .foodsForRestaurant('rest_roma_woodfire')
            .any((f) => f.foodId == 'food_admin_test'),
        isTrue,
      );

      await restaurantProvider.toggleFoodAvailability('food_admin_test');
      final toggled = restaurantProvider.foods
          .firstWhere((f) => f.foodId == 'food_admin_test');
      expect(toggled.isAvailable, isFalse);

      await restaurantProvider.deleteFood('food_admin_test');
      expect(
        restaurantProvider.foods.any((f) => f.foodId == 'food_admin_test'),
        isFalse,
      );

      // Delivery person accepts a ready order and marks it delivered
      final cart = CartProvider(persistLocally: false);
      final roma = restaurantProvider.restaurantById('rest_roma_woodfire')!;
      final margherita = DemoData.foods.firstWhere(
        (f) => f.foodId == 'food_margherita',
      );
      cart.addItem(food: margherita, restaurant: roma, quantity: 1);

      final order = (await orderProvider.placeOrder(
        customerId: 'cust_1',
        customerName: 'Selam',
        customerPhone: '0911223344',
        restaurantId: roma.restaurantId,
        restaurantName: roma.restaurantName,
        cartItems: cart.items,
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        paymentMethod: PaymentMethod.cashOnDelivery,
      ))!;

      await orderProvider.updateOrderStatus(
        order.orderId,
        OrderStatus.readyForPickup,
      );
      expect(orderProvider.readyForDeliveryOrders.length, 1);

      final delivery = await deliveryProvider.acceptAssignment(
        orderId: order.orderId,
        deliveryPersonId: 'driver_1',
      );
      await deliveryProvider.updateDelivery(
        deliveryId: delivery.deliveryId,
        status: DeliveryStatus.delivered,
        currentLocation: 'Delivered to customer',
      );
      await orderProvider.updateOrderStatus(
        order.orderId,
        OrderStatus.delivered,
      );

      expect(
        deliveryProvider.deliveryForOrder(order.orderId)?.deliveryStatus,
        DeliveryStatus.delivered,
      );
      expect(
        orderProvider.orderById(order.orderId)?.orderStatus,
        OrderStatus.delivered,
      );
    });
  });
}
