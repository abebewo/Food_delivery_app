import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:food_delivery_app/core/constants/app_config.dart';
import 'package:food_delivery_app/core/widgets/user_data_scope.dart';
import 'package:food_delivery_app/main.dart';
import 'package:food_delivery_app/models/delivery_model.dart';
import 'package:food_delivery_app/models/order_model.dart';
import 'package:food_delivery_app/models/review_model.dart';
import 'package:food_delivery_app/models/user_model.dart';
import 'package:food_delivery_app/providers/auth_provider.dart';
import 'package:food_delivery_app/providers/cart_provider.dart';
import 'package:food_delivery_app/providers/delivery_provider.dart';
import 'package:food_delivery_app/providers/order_provider.dart';
import 'package:food_delivery_app/providers/restaurant_provider.dart';
import 'package:food_delivery_app/providers/review_provider.dart';
import 'package:food_delivery_app/screens/auth/welcome_screen.dart';
import 'package:food_delivery_app/screens/home/home_shell.dart';
import 'package:food_delivery_app/services/auth_service.dart';
import 'package:food_delivery_app/services/database_service.dart';

UserModel _user(String id, {UserRole role = UserRole.customer}) {
  return UserModel(
    userId: id,
    fullName: 'User $id',
    email: '$id@example.com',
    phone: '0911223344',
    role: role,
  );
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({Stream<UserModel?>? authState})
      : _authState = authState ?? const Stream<UserModel?>.empty();

  final Stream<UserModel?> _authState;
  bool logoutCalled = false;

  @override
  Stream<UserModel?> watchAuthState() => _authState;

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }
}

OrderModel _order(
  String id, {
  String customerId = 'cust_1',
  OrderStatus status = OrderStatus.orderPlaced,
}) {
  return OrderModel(
    orderId: id,
    customerId: customerId,
    restaurantId: 'rest_1',
    restaurantName: 'Test Restaurant',
    foodItems: const [
      OrderItemModel(
        foodId: 'food_1',
        foodName: 'Test Food',
        unitPrice: 10,
        quantity: 1,
      ),
    ],
    deliveryAddress: 'Bole, Addis Ababa',
    customerName: 'Test Customer',
    customerPhone: '0911223344',
    subtotal: 10,
    deliveryFee: 2,
    totalAmount: 12,
    paymentMethod: PaymentMethod.cashOnDelivery,
    paymentStatus: PaymentStatus.pending,
    orderStatus: status,
    createdAt: DateTime(2026, 1, 1),
  );
}

ReviewModel _review(String id, {String customerId = 'cust_1'}) {
  return ReviewModel(
    reviewId: id,
    customerId: customerId,
    customerName: 'Test Customer',
    restaurantId: 'rest_1',
    orderId: 'o_$id',
    rating: 5,
    comment: 'Great food',
    createdAt: DateTime(2026, 1, 2),
  );
}

DeliveryModel _delivery(
  String id, {
  String orderId = 'o1',
  String deliveryPersonId = 'driver_1',
}) {
  return DeliveryModel(
    deliveryId: id,
    orderId: orderId,
    deliveryPersonId: deliveryPersonId,
    currentLocation: 'At restaurant',
    deliveryStatus: DeliveryStatus.assigned,
  );
}

class _FakeDatabaseService extends DatabaseService {
  final List<String> calls = [];
  final Map<String, List<OrderModel>> ordersByCustomer = {};
  final Map<String, Completer<List<OrderModel>>> pendingByCustomer = {};
  List<OrderModel> allOrders = const [];
  List<OrderModel> deliveryPersonOrders = const [];
  List<ReviewModel> reviews = const [];
  List<DeliveryModel> deliveries = const [];
  List<DeliveryModel> personDeliveries = const [];

  @override
  Future<List<OrderModel>> getOrdersForCustomer(String customerId) async {
    calls.add('getOrdersForCustomer:$customerId');
    final pending = pendingByCustomer.remove(customerId);
    if (pending != null) return pending.future;
    return ordersByCustomer[customerId] ?? const [];
  }

  @override
  Future<List<OrderModel>> getAllOrders() async {
    calls.add('getAllOrders');
    return allOrders;
  }

  @override
  Future<List<OrderModel>> getOrdersForDeliveryPerson(
    String deliveryPersonId,
  ) async {
    calls.add('getOrdersForDeliveryPerson:$deliveryPersonId');
    return deliveryPersonOrders;
  }

  @override
  Future<List<ReviewModel>> getReviews() async {
    calls.add('getReviews');
    return reviews;
  }

  @override
  Future<List<DeliveryModel>> getDeliveries() async {
    calls.add('getDeliveries');
    return deliveries;
  }

  @override
  Future<List<DeliveryModel>> getDeliveriesForPerson(
    String deliveryPersonId,
  ) async {
    calls.add('getDeliveriesForPerson:$deliveryPersonId');
    return personDeliveries;
  }
}

Future<({AuthProvider provider, StreamController<UserModel?> controller})>
    _buildAuth() async {
  final controller = StreamController<UserModel?>.broadcast();
  final provider = AuthProvider(
    authService: _FakeAuthService(authState: controller.stream),
  );
  final ready = provider.initialize();
  controller.add(null);
  await ready;
  return (provider: provider, controller: controller);
}

Future<void> _pumpScope(
  WidgetTester tester, {
  required AuthProvider auth,
  required OrderProvider order,
  required ReviewProvider review,
  required DeliveryProvider delivery,
}) {
  return tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: order),
        ChangeNotifierProvider.value(value: review),
        ChangeNotifierProvider.value(value: delivery),
      ],
      child: MaterialApp(
        home: UserDataScope(child: Scaffold(body: Text('ready'))),
      ),
    ),
  );
}

Future<void> _emitAuth(
  WidgetTester tester,
  StreamController<UserModel?> controller,
  UserModel? user,
) async {
  controller.add(user);
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    AppConfig.useFirebase = false;
  });

  group('Phase 11 — Task 1: auth state detection', () {
    test('initialize loads the profile from the auth state stream', () async {
      final controller = StreamController<UserModel?>.broadcast();
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.add(_user('u1'));
      await ready;

      expect(provider.status, AuthStatus.authenticated);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.user?.userId, 'u1');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);

      provider.dispose();
      await controller.close();
    });

    test('initialize with no signed-in user sets unauthenticated', () async {
      final controller = StreamController<UserModel?>.broadcast();
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.add(null);
      await ready;

      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.user, isNull);
      expect(provider.isLoading, isFalse);

      provider.dispose();
      await controller.close();
    });

    test('stream error sets unauthenticated and a clear error message',
        () async {
      final controller = StreamController<UserModel?>.broadcast();
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.addError(AuthException('Could not load your profile.'));
      await ready;

      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.user, isNull);
      expect(provider.errorMessage, 'Could not load your profile.');
      expect(provider.isLoading, isFalse);

      provider.dispose();
      await controller.close();
    });

    test('stream changes update the user after login and account switch',
        () async {
      final controller = StreamController<UserModel?>.broadcast();
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.add(_user('u1'));
      await ready;

      controller.add(_user('u2', role: UserRole.deliveryPerson));
      await Future<void>.delayed(Duration.zero);
      expect(provider.user?.userId, 'u2');
      expect(provider.user?.role, UserRole.deliveryPerson);

      controller.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.user, isNull);

      provider.dispose();
      await controller.close();
    });

    test('initialize twice keeps only one auth listener', () async {
      var listenCount = 0;
      final controller = StreamController<UserModel?>.broadcast(
        onListen: () => listenCount++,
      );
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.add(_user('u1'));
      await ready;

      await provider.initialize();
      expect(listenCount, 1);

      provider.dispose();
      await controller.close();
    });

    test('dispose cancels the auth listener and ignores later events',
        () async {
      final controller = StreamController<UserModel?>.broadcast();
      final provider = AuthProvider(
        authService: _FakeAuthService(authState: controller.stream),
      );

      final ready = provider.initialize();
      controller.add(_user('u1'));
      await ready;

      provider.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(controller.hasListener, isFalse);

      controller.add(_user('u2'));
      await Future<void>.delayed(Duration.zero);
      expect(provider.user?.userId, 'u1');

      await controller.close();
    });

    test('logout clears the signed-in user', () async {
      final controller = StreamController<UserModel?>.broadcast();
      final service = _FakeAuthService(authState: controller.stream);
      final provider = AuthProvider(authService: service);

      final ready = provider.initialize();
      controller.add(_user('u1'));
      await ready;

      await provider.logout();

      expect(service.logoutCalled, isTrue);
      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.user, isNull);
      expect(provider.isLoading, isFalse);

      provider.dispose();
      await controller.close();
    });

    test('local demo mode restores the session from SharedPreferences',
        () async {
      final storedUser = _user('local_1');
      SharedPreferences.setMockInitialValues({
        AppConfig.localUsersKey: jsonEncode([
          {...storedUser.toMap(), 'passwordHash': 'hash'},
        ]),
        AppConfig.localSessionUserIdKey: 'local_1',
      });

      final provider = AuthProvider(authService: AuthService());
      await provider.initialize();

      expect(provider.status, AuthStatus.authenticated);
      expect(provider.user?.userId, 'local_1');
      expect(provider.isLoading, isFalse);

      provider.dispose();
    });
  });

  group('Phase 11 — Task 2: startup and user data scope', () {
    testWidgets('startup while signed out loads catalog and cart, not user data',
        (WidgetTester tester) async {
      AppConfig.useFirebase = false;
      SharedPreferences.setMockInitialValues({
        AppConfig.localOrdersKey: jsonEncode([_order('local_o1').toMap()]),
        AppConfig.localReviewsKey: jsonEncode([_review('local_r1').toMap()]),
        AppConfig.localDeliveriesKey:
            jsonEncode([_delivery('local_d1').toMap()]),
      });

      await tester.pumpWidget(const FoodDeliveryApp());
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      final context = tester.element(find.byType(WelcomeScreen));
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final reviewProvider =
          Provider.of<ReviewProvider>(context, listen: false);
      final deliveryProvider =
          Provider.of<DeliveryProvider>(context, listen: false);
      final restaurantProvider =
          Provider.of<RestaurantProvider>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);

      expect(orderProvider.orders, isEmpty);
      expect(reviewProvider.reviews, isEmpty);
      expect(deliveryProvider.deliveries, isEmpty);
      expect(restaurantProvider.restaurants, isNotEmpty);
      expect(cartProvider.isLoaded, isTrue);
    });

    testWidgets('UserDataScope loads nothing while signed out',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService()
        ..ordersByCustomer['cust_1'] = [_order('o1')]
        ..reviews = [_review('r1')];
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();

      expect(db.calls, isEmpty);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);
      expect(delivery.deliveries, isEmpty);
      await auth.controller.close();
    });

    testWidgets('authenticated customer loads only own orders and reviews',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService()
        ..ordersByCustomer['cust_1'] = [_order('o1', customerId: 'cust_1')]
        ..ordersByCustomer['cust_2'] = [_order('o2', customerId: 'cust_2')]
        ..allOrders = [_order('o2', customerId: 'cust_2')]
        ..reviews = [_review('r1')];
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();
      await _emitAuth(tester, auth.controller, _user('cust_1'));

      expect(db.calls, contains('getOrdersForCustomer:cust_1'));
      expect(db.calls, contains('getReviews'));
      expect(db.calls, isNot(contains('getAllOrders')));
      expect(
        db.calls.where((call) => call.contains('Delivery')),
        isEmpty,
      );
      expect(order.orders.length, 1);
      expect(order.orders.single.orderId, 'o1');
      expect(order.orders.single.customerId, 'cust_1');
      expect(review.reviews.single.reviewId, 'r1');
      expect(delivery.deliveries, isEmpty);
      await auth.controller.close();
    });

    testWidgets('authenticated admin loads all orders and deliveries',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService()
        ..allOrders = [_order('oa')]
        ..reviews = [_review('ra')]
        ..deliveries = [_delivery('da')];
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();
      await _emitAuth(
        tester,
        auth.controller,
        _user('admin_1', role: UserRole.restaurantAdmin),
      );

      expect(db.calls, contains('getAllOrders'));
      expect(db.calls, contains('getDeliveries'));
      expect(db.calls, contains('getReviews'));
      expect(
        db.calls.where((call) => call.startsWith('getOrdersForCustomer')),
        isEmpty,
      );
      expect(
        db.calls.where((call) => call.contains('ForPerson')),
        isEmpty,
      );
      expect(order.orders.single.orderId, 'oa');
      expect(delivery.deliveries.single.deliveryId, 'da');
      expect(review.reviews.single.reviewId, 'ra');
      await auth.controller.close();
    });

    testWidgets('delivery person loads only scoped orders and deliveries',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService()
        ..deliveryPersonOrders = [
          _order('od', status: OrderStatus.readyForPickup),
        ]
        ..personDeliveries = [_delivery('dd', orderId: 'od')]
        ..reviews = [_review('rd')];
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();
      await _emitAuth(
        tester,
        auth.controller,
        _user('driver_1', role: UserRole.deliveryPerson),
      );

      expect(
        db.calls,
        contains('getOrdersForDeliveryPerson:driver_1'),
      );
      expect(db.calls, contains('getDeliveriesForPerson:driver_1'));
      expect(db.calls, contains('getReviews'));
      expect(db.calls, isNot(contains('getAllOrders')));
      expect(db.calls, isNot(contains('getDeliveries')));
      expect(
        db.calls.where((call) => call.startsWith('getOrdersForCustomer')),
        isEmpty,
      );
      expect(order.orders.single.orderId, 'od');
      expect(delivery.deliveries.single.deliveryId, 'dd');
      expect(review.reviews.single.reviewId, 'rd');
      await auth.controller.close();
    });

    testWidgets('account switch clears old data and logout clears all data',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService()
        ..ordersByCustomer['cust_1'] = [_order('o1', customerId: 'cust_1')]
        ..reviews = [_review('r1')];
      final secondLoad = Completer<List<OrderModel>>();
      db.pendingByCustomer['cust_2'] = secondLoad;
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();
      await _emitAuth(tester, auth.controller, _user('cust_1'));
      expect(order.orders.single.orderId, 'o1');
      expect(review.reviews, isNotEmpty);

      // Switch to another customer. Old data is cleared during the load.
      await _emitAuth(tester, auth.controller, _user('cust_2'));
      expect(db.calls, contains('getOrdersForCustomer:cust_2'));
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);

      secondLoad.complete([_order('o2', customerId: 'cust_2')]);
      await tester.pumpAndSettle();
      expect(order.orders.single.orderId, 'o2');

      // Logout clears all user-specific data.
      await _emitAuth(tester, auth.controller, null);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);
      expect(delivery.deliveries, isEmpty);
      await auth.controller.close();
    });

    testWidgets('logout ignores a late response from an earlier load',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
      final pending = Completer<List<OrderModel>>();
      db.pendingByCustomer['cust_1'] = pending;
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery =
          DeliveryProvider(databaseService: db, persistLocally: false);
      final auth = await _buildAuth();
      AppConfig.useFirebase = true;

      await _pumpScope(
        tester,
        auth: auth.provider,
        order: order,
        review: review,
        delivery: delivery,
      );
      await tester.pumpAndSettle();
      await _emitAuth(tester, auth.controller, _user('cust_1'));
      expect(order.isLoading, isTrue);

      await _emitAuth(tester, auth.controller, null);
      pending.complete([_order('o1')]);
      await tester.pumpAndSettle();

      expect(order.orders, isEmpty);
      expect(order.isLoading, isFalse);
      await auth.controller.close();
    });

    testWidgets('demo mode startup restores session and loads local orders',
        (WidgetTester tester) async {
      AppConfig.useFirebase = false;
      final localUser = _user('local_1');
      SharedPreferences.setMockInitialValues({
        AppConfig.localUsersKey: jsonEncode([
          {...localUser.toMap(), 'passwordHash': 'hash'},
        ]),
        AppConfig.localSessionUserIdKey: 'local_1',
        AppConfig.localOrdersKey: jsonEncode([
          _order('local_o1', customerId: 'local_1').toMap(),
        ]),
      });

      await tester.pumpWidget(const FoodDeliveryApp());
      await tester.pumpAndSettle();

      expect(find.byType(HomeShell), findsOneWidget);
      final context = tester.element(find.byType(HomeShell));
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final reviewProvider =
          Provider.of<ReviewProvider>(context, listen: false);
      final restaurantProvider =
          Provider.of<RestaurantProvider>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);

      expect(orderProvider.orders.single.orderId, 'local_o1');
      expect(reviewProvider.reviews, isNotEmpty);
      expect(restaurantProvider.restaurants, isNotEmpty);
      expect(cartProvider.isLoaded, isTrue);
    });
  });
}
