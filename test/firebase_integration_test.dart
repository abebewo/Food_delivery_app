import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:food_delivery_app/core/constants/app_config.dart';
import 'package:food_delivery_app/core/widgets/user_data_scope.dart';
import 'package:food_delivery_app/main.dart';
import 'package:food_delivery_app/models/cart_item_model.dart';
import 'package:food_delivery_app/models/delivery_model.dart';
import 'package:food_delivery_app/models/food_model.dart';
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
  final Map<String, StreamController<List<OrderModel>>>
      _customerOrderStreams = {};
  final Map<String, StreamController<List<DeliveryModel>>>
      _personDeliveryStreams = {};
  final StreamController<List<OrderModel>> adminOrderStream =
      StreamController.broadcast();
  final StreamController<List<OrderModel>> deliveryOrderStream =
      StreamController.broadcast();
  final StreamController<List<ReviewModel>> reviewStream =
      StreamController.broadcast();
  final StreamController<List<DeliveryModel>> allDeliveryStream =
      StreamController.broadcast();

  Future<void> Function(OrderModel order)? onCreateOrder;
  Future<void> Function(ReviewModel review)? onCreateReview;

  StreamController<List<OrderModel>> customerOrderStream(String customerId) {
    return _customerOrderStreams.putIfAbsent(
      customerId,
      () => StreamController<List<OrderModel>>.broadcast(),
    );
  }

  StreamController<List<DeliveryModel>> personDeliveryStream(
    String deliveryPersonId,
  ) {
    return _personDeliveryStreams.putIfAbsent(
      deliveryPersonId,
      () => StreamController<List<DeliveryModel>>.broadcast(),
    );
  }

  @override
  Stream<List<OrderModel>> watchOrdersForCustomer(String customerId) {
    calls.add('watchOrdersForCustomer:$customerId');
    return customerOrderStream(customerId).stream;
  }

  @override
  Stream<List<OrderModel>> watchAllOrders() {
    calls.add('watchAllOrders');
    return adminOrderStream.stream;
  }

  @override
  Stream<List<OrderModel>> watchOrdersForDeliveryPerson(
    String deliveryPersonId,
  ) {
    calls.add('watchOrdersForDeliveryPerson:$deliveryPersonId');
    return deliveryOrderStream.stream;
  }

  @override
  Stream<List<ReviewModel>> watchReviews() {
    calls.add('watchReviews');
    return reviewStream.stream;
  }

  @override
  Stream<List<DeliveryModel>> watchAllDeliveries() {
    calls.add('watchAllDeliveries');
    return allDeliveryStream.stream;
  }

  @override
  Stream<List<DeliveryModel>> watchDeliveriesForPerson(
    String deliveryPersonId,
  ) {
    calls.add('watchDeliveriesForPerson:$deliveryPersonId');
    return personDeliveryStream(deliveryPersonId).stream;
  }

  @override
  Future<void> createOrder(OrderModel order) async {
    calls.add('createOrder:${order.orderId}');
    await onCreateOrder?.call(order);
  }

  @override
  Future<void> createReview(ReviewModel review) async {
    calls.add('createReview:${review.reviewId}');
    await onCreateReview?.call(review);
  }

  Future<void> closeStreams() async {
    for (final controller in _customerOrderStreams.values) {
      await controller.close();
    }
    for (final controller in _personDeliveryStreams.values) {
      await controller.close();
    }
    await adminOrderStream.close();
    await deliveryOrderStream.close();
    await reviewStream.close();
    await allDeliveryStream.close();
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
      final db = _FakeDatabaseService();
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
      await db.closeStreams();
    });

    testWidgets('authenticated customer watches only own orders and reviews',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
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

      expect(db.calls, contains('watchOrdersForCustomer:cust_1'));
      expect(db.calls, contains('watchReviews'));
      expect(db.calls, isNot(contains('watchAllOrders')));
      expect(
        db.calls.where((call) => call.contains('Delivery')),
        isEmpty,
      );

      db.customerOrderStream('cust_1').add([
        _order('o1', customerId: 'cust_1'),
      ]);
      db.customerOrderStream('cust_2').add([
        _order('o2', customerId: 'cust_2'),
      ]);
      db.reviewStream.add([_review('r1')]);
      await tester.pump();
      await tester.pump();

      expect(order.orders.length, 1);
      expect(order.orders.single.orderId, 'o1');
      expect(order.orders.single.customerId, 'cust_1');
      expect(review.reviews.single.reviewId, 'r1');
      expect(delivery.deliveries, isEmpty);
      expect(
        db.calls.where((call) => call.contains('cust_2')),
        isEmpty,
      );
      await auth.controller.close();
      await db.closeStreams();
    });

    testWidgets('authenticated admin watches all orders and deliveries',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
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

      expect(db.calls, contains('watchAllOrders'));
      expect(db.calls, contains('watchAllDeliveries'));
      expect(db.calls, contains('watchReviews'));
      expect(
        db.calls.where((call) => call.startsWith('watchOrdersForCustomer')),
        isEmpty,
      );
      expect(
        db.calls.where((call) => call.contains('ForPerson')),
        isEmpty,
      );

      db.adminOrderStream.add([_order('oa')]);
      db.allDeliveryStream.add([_delivery('da')]);
      db.reviewStream.add([_review('ra')]);
      await tester.pump();
      await tester.pump();

      expect(order.orders.single.orderId, 'oa');
      expect(delivery.deliveries.single.deliveryId, 'da');
      expect(review.reviews.single.reviewId, 'ra');
      await auth.controller.close();
      await db.closeStreams();
    });

    testWidgets('delivery person watches only scoped orders and deliveries',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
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
        contains('watchOrdersForDeliveryPerson:driver_1'),
      );
      expect(db.calls, contains('watchDeliveriesForPerson:driver_1'));
      expect(db.calls, contains('watchReviews'));
      expect(db.calls, isNot(contains('watchAllOrders')));
      expect(db.calls, isNot(contains('watchAllDeliveries')));
      expect(
        db.calls.where((call) => call.startsWith('watchOrdersForCustomer')),
        isEmpty,
      );

      db.deliveryOrderStream.add([
        _order('od', status: OrderStatus.readyForPickup),
      ]);
      db.personDeliveryStream('driver_1').add([
        _delivery('dd', orderId: 'od'),
      ]);
      db.reviewStream.add([_review('rd')]);
      await tester.pump();
      await tester.pump();

      expect(order.orders.single.orderId, 'od');
      expect(delivery.deliveries.single.deliveryId, 'dd');
      expect(review.reviews.single.reviewId, 'rd');
      await auth.controller.close();
      await db.closeStreams();
    });

    testWidgets('account switch clears old data and logout clears all data',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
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

      db.customerOrderStream('cust_1').add([
        _order('o1', customerId: 'cust_1'),
      ]);
      db.reviewStream.add([_review('r1')]);
      await tester.pump();
      await tester.pump();
      expect(order.orders.single.orderId, 'o1');
      expect(review.reviews, isNotEmpty);

      // Switch to another customer. Old listeners stop and old data clears.
      await _emitAuth(tester, auth.controller, _user('cust_2'));
      expect(db.calls, contains('watchOrdersForCustomer:cust_2'));
      expect(db.customerOrderStream('cust_1').hasListener, isFalse);
      expect(db.customerOrderStream('cust_2').hasListener, isTrue);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);

      db.customerOrderStream('cust_1').add([
        _order('o1_late', customerId: 'cust_1'),
      ]);
      await tester.pump();
      await tester.pump();
      expect(order.orders, isEmpty);

      db.customerOrderStream('cust_2').add([
        _order('o2', customerId: 'cust_2'),
      ]);
      await tester.pump();
      await tester.pump();
      expect(order.orders.single.orderId, 'o2');

      // Logout cancels all listeners and clears all user-specific data.
      await _emitAuth(tester, auth.controller, null);
      expect(db.customerOrderStream('cust_2').hasListener, isFalse);
      expect(db.reviewStream.hasListener, isFalse);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);
      expect(delivery.deliveries, isEmpty);
      await auth.controller.close();
      await db.closeStreams();
    });

    testWidgets('logout cancels streams and ignores later events',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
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
      expect(db.customerOrderStream('cust_1').hasListener, isTrue);

      await _emitAuth(tester, auth.controller, null);
      expect(db.customerOrderStream('cust_1').hasListener, isFalse);
      expect(order.orders, isEmpty);
      expect(order.isLoading, isFalse);

      db.customerOrderStream('cust_1').add([_order('o1')]);
      await tester.pump();
      await tester.pump();
      expect(order.orders, isEmpty);
      await auth.controller.close();
      await db.closeStreams();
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

  group('Phase 11 — Task 3: real-time updates', () {
    test('live order status changes update the customer provider', () async {
      final db = _FakeDatabaseService();
      final provider = OrderProvider(databaseService: db, persistLocally: false);
      AppConfig.useFirebase = true;

      provider.startRealtimeForCustomer('cust_1');
      final controller = db.customerOrderStream('cust_1');
      controller.add([_order('o1')]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.orderById('o1')?.orderStatus, OrderStatus.orderPlaced);

      controller.add([
        _order('o1').copyWith(orderStatus: OrderStatus.delivered),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.orderById('o1')?.orderStatus, OrderStatus.delivered);
      expect(provider.errorMessage, isNull);
      expect(
        db.calls.where((call) => call == 'watchOrdersForCustomer:cust_1').length,
        1,
      );

      provider.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(controller.hasListener, isFalse);
      await db.closeStreams();
    });

    test('new review snapshots update the review list', () async {
      final db = _FakeDatabaseService();
      final provider = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      AppConfig.useFirebase = true;

      provider.startRealtime();
      db.reviewStream.add([_review('r1')]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.reviews.length, 1);

      db.reviewStream.add([_review('r2'), _review('r1')]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.reviews.length, 2);
      expect(provider.reviews.any((review) => review.reviewId == 'r2'), isTrue);
      provider.dispose();
      await db.closeStreams();
    });

    test('delivery order merge removes duplicate order IDs', () {
      final ready = _order('shared', status: OrderStatus.readyForPickup);
      final readyOnly = _order(
        'ready_only',
        status: OrderStatus.readyForPickup,
      );
      final assigned = _order(
        'shared',
        status: OrderStatus.outForDelivery,
      );

      final merged = DatabaseService.combineDeliveryOrders(
        readyOrders: [ready, readyOnly],
        assignedOrders: [assigned],
      );

      expect(merged.length, 2);
      expect(
        merged.singleWhere((order) => order.orderId == 'shared').orderStatus,
        OrderStatus.outForDelivery,
      );
    });

    test('delivery assignments update admin and delivery providers', () async {
      final db = _FakeDatabaseService();
      final admin = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
      final driver = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
      AppConfig.useFirebase = true;

      admin.startRealtimeForAdmin();
      driver.startRealtimeForDeliveryPerson('driver_1');

      final first = _delivery('d1', orderId: 'o1');
      db.allDeliveryStream.add([first]);
      db.personDeliveryStream('driver_1').add([first]);
      await Future<void>.delayed(Duration.zero);
      expect(admin.deliveries.length, 1);
      expect(driver.deliveries.length, 1);

      final updated = first.copyWith(
        deliveryStatus: DeliveryStatus.onTheWay,
        currentLocation: 'On the way',
      );
      final second = _delivery('d2', orderId: 'o2');
      db.allDeliveryStream.add([updated, second]);
      db.personDeliveryStream('driver_1').add([updated]);
      await Future<void>.delayed(Duration.zero);

      expect(admin.deliveries.length, 2);
      expect(driver.deliveries.length, 1);
      expect(
        driver.deliveries.single.deliveryStatus,
        DeliveryStatus.onTheWay,
      );
      expect(driver.deliveries.single.currentLocation, 'On the way');
      admin.dispose();
      driver.dispose();
      await db.closeStreams();
    });

    test('stream errors set errors and do not load demo data', () async {
      final db = _FakeDatabaseService();
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: true,
      );
      final delivery = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
      AppConfig.useFirebase = true;

      order.startRealtimeForCustomer('cust_1');
      review.startRealtime();
      delivery.startRealtimeForDeliveryPerson('driver_1');

      db.customerOrderStream('cust_1').addError(StateError('offline'));
      db.reviewStream.addError(StateError('offline'));
      db.personDeliveryStream('driver_1').addError(StateError('offline'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(order.errorMessage, isNotNull);
      expect(review.errorMessage, isNotNull);
      expect(delivery.errorMessage, isNotNull);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);
      expect(delivery.deliveries, isEmpty);
      expect(order.isLoading, isFalse);
      expect(review.isLoading, isFalse);
      expect(delivery.isLoading, isFalse);

      // The same listeners resume after the connection returns. No new
      // subscriptions are created.
      db.customerOrderStream('cust_1').add([_order('o1')]);
      db.reviewStream.add([_review('r1')]);
      db.personDeliveryStream('driver_1').add([_delivery('d1')]);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(order.orders.single.orderId, 'o1');
      expect(review.reviews.single.reviewId, 'r1');
      expect(delivery.deliveries.single.deliveryId, 'd1');
      expect(order.errorMessage, isNull);
      expect(review.errorMessage, isNull);
      expect(delivery.errorMessage, isNull);
      expect(
        db.calls.where((call) => call == 'watchOrdersForCustomer:cust_1').length,
        1,
      );
      expect(db.calls.where((call) => call == 'watchReviews').length, 1);
      expect(
        db.calls
            .where((call) => call == 'watchDeliveriesForPerson:driver_1')
            .length,
        1,
      );
      order.dispose();
      review.dispose();
      delivery.dispose();
      await db.closeStreams();
    });

    test('repeated start calls do not create duplicate subscriptions', () async {
      final db = _FakeDatabaseService();
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
      AppConfig.useFirebase = true;

      order.startRealtimeForCustomer('cust_1');
      order.startRealtimeForCustomer('cust_1');
      review.startRealtime();
      review.startRealtime();
      delivery.startRealtimeForDeliveryPerson('driver_1');
      delivery.startRealtimeForDeliveryPerson('driver_1');

      expect(
        db.calls.where((call) => call == 'watchOrdersForCustomer:cust_1').length,
        1,
      );
      expect(db.calls.where((call) => call == 'watchReviews').length, 1);
      expect(
        db.calls
            .where((call) => call == 'watchDeliveriesForPerson:driver_1')
            .length,
        1,
      );
      expect(db.customerOrderStream('cust_1').hasListener, isTrue);
      expect(db.reviewStream.hasListener, isTrue);
      expect(db.personDeliveryStream('driver_1').hasListener, isTrue);

      order.dispose();
      review.dispose();
      delivery.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(db.customerOrderStream('cust_1').hasListener, isFalse);
      expect(db.reviewStream.hasListener, isFalse);
      expect(db.personDeliveryStream('driver_1').hasListener, isFalse);
      await db.closeStreams();
    });

    testWidgets('admin logout cancels all live listeners',
        (WidgetTester tester) async {
      final db = _FakeDatabaseService();
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      final delivery = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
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
      expect(db.adminOrderStream.hasListener, isTrue);
      expect(db.allDeliveryStream.hasListener, isTrue);
      expect(db.reviewStream.hasListener, isTrue);

      await _emitAuth(tester, auth.controller, null);
      expect(db.adminOrderStream.hasListener, isFalse);
      expect(db.allDeliveryStream.hasListener, isFalse);
      expect(db.reviewStream.hasListener, isFalse);
      expect(order.orders, isEmpty);
      expect(review.reviews, isEmpty);
      expect(delivery.deliveries, isEmpty);
      await auth.controller.close();
      await db.closeStreams();
    });

    test('local writes and snapshots do not create duplicate records',
        () async {
      final db = _FakeDatabaseService();
      final orderProvider =
          OrderProvider(databaseService: db, persistLocally: false);
      final reviewProvider = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: false,
      );
      AppConfig.useFirebase = true;

      orderProvider.startRealtimeForCustomer('cust_1');
      reviewProvider.startRealtime();

      db.onCreateOrder = (order) async {
        db.customerOrderStream('cust_1').add([order]);
        await Future<void>.delayed(Duration.zero);
      };
      db.onCreateReview = (review) async {
        db.reviewStream.add([review]);
        await Future<void>.delayed(Duration.zero);
      };

      const food = FoodModel(
        foodId: 'food_1',
        restaurantId: 'rest_1',
        categoryId: 'cat_1',
        foodName: 'Test Food',
        description: 'Test description',
        price: 10,
      );
      final placed = await orderProvider.placeOrder(
        customerId: 'cust_1',
        customerName: 'Test Customer',
        customerPhone: '0911223344',
        restaurantId: 'rest_1',
        restaurantName: 'Test Restaurant',
        cartItems: const [
          CartItemModel(food: food, quantity: 1),
        ],
        deliveryAddress: 'Bole, Addis Ababa',
        subtotal: 10,
        deliveryFee: 2,
        paymentMethod: PaymentMethod.cashOnDelivery,
      );
      await Future<void>.delayed(Duration.zero);

      expect(placed, isNotNull);
      expect(
        orderProvider.orders
            .where((order) => order.orderId == placed!.orderId)
            .length,
        1,
      );

      final reviewError = await reviewProvider.submitReview(
        order: _order('delivered_order', status: OrderStatus.delivered),
        customerId: 'cust_1',
        customerName: 'Test Customer',
        restaurantId: 'rest_1',
        rating: 5,
        comment: 'Great food',
      );
      await Future<void>.delayed(Duration.zero);

      expect(reviewError, isNull);
      expect(reviewProvider.reviews.length, 1);
      orderProvider.dispose();
      reviewProvider.dispose();
      await db.closeStreams();
    });

    test('demo mode does not start Firebase streams', () async {
      final db = _FakeDatabaseService();
      final order = OrderProvider(databaseService: db, persistLocally: false);
      final review = ReviewProvider(
        databaseService: db,
        persistLocally: false,
        seedDemoReviews: true,
      );
      final delivery = DeliveryProvider(
        databaseService: db,
        persistLocally: false,
      );
      AppConfig.useFirebase = false;

      order.startRealtimeForCustomer('cust_1');
      order.startRealtimeForAdmin();
      order.startRealtimeForDeliveryPerson('driver_1');
      review.startRealtime();
      delivery.startRealtimeForAdmin();
      delivery.startRealtimeForDeliveryPerson('driver_1');

      expect(db.calls, isEmpty);
      expect(db.customerOrderStream('cust_1').hasListener, isFalse);
      expect(db.reviewStream.hasListener, isFalse);
      expect(db.personDeliveryStream('driver_1').hasListener, isFalse);

      await review.loadReviews();
      expect(review.reviews, isNotEmpty);
      order.dispose();
      review.dispose();
      delivery.dispose();
      await db.closeStreams();
    });
  });
}
