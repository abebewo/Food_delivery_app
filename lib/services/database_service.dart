import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_config.dart';
import '../models/category_model.dart';
import '../models/delivery_model.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/restaurant_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';

/// Reads and writes user profile documents.
///
/// With Firebase enabled, data lives in the `users` Firestore collection.
/// In local demo mode, [AuthService] stores profiles itself — this class
/// is mainly used once Firebase is connected.
class DatabaseService {
  DatabaseService({FirebaseFirestore? firestore})
      : _firestore = firestore ??
            (AppConfig.useFirebase ? FirebaseFirestore.instance : null);

  final FirebaseFirestore? _firestore;

  CollectionReference<Map<String, dynamic>> get _users {
    final db = _firestore;
    if (db == null) {
      throw StateError('Firestore is not available in local demo mode.');
    }
    return db.collection('users');
  }

  Future<void> createUser(UserModel user) async {
    if (!AppConfig.useFirebase) return;
    await _users.doc(user.userId).set(user.toMap());
  }

  Future<UserModel?> getUser(String userId) async {
    if (!AppConfig.useFirebase) return null;
    final snapshot = await _users.doc(userId).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return UserModel.fromMap(snapshot.data()!);
  }

  Future<void> updateUser(UserModel user) async {
    if (!AppConfig.useFirebase) return;
    await _users.doc(user.userId).update(user.toMap());
  }

  Stream<UserModel?> watchUser(String userId) {
    if (!AppConfig.useFirebase) {
      return Stream<UserModel?>.value(null);
    }
    return _users.doc(userId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return UserModel.fromMap(snapshot.data()!);
    });
  }

  /// Fetches all food categories from the `categories` Firestore collection.
  Future<List<CategoryModel>> getCategories() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('categories').get();
    return snapshot.docs
        .map((doc) => CategoryModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Fetches all restaurants from the `restaurants` Firestore collection.
  Future<List<RestaurantModel>> getRestaurants() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('restaurants').get();
    return snapshot.docs
        .map((doc) => RestaurantModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Fetches all food items from the `foods` Firestore collection.
  Future<List<FoodModel>> getFoods() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('foods').get();
    return snapshot.docs
        .map((doc) => FoodModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Saves a newly placed order in the `orders` Firestore collection.
  Future<void> createOrder(OrderModel order) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db.collection('orders').doc(order.orderId).set(order.toMap());
  }

  /// Fetches orders belonging to [customerId], newest first.
  Future<List<OrderModel>> getOrdersForCustomer(String customerId) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .get();
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  /// Watches orders belonging to [customerId], newest first.
  Stream<List<OrderModel>> watchOrdersForCustomer(String customerId) {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<OrderModel>>.empty();
    }

    return db
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map(_ordersFromSnapshot);
  }

  /// Fetches orders that are ready for pickup and not yet delivered.
  Future<List<OrderModel>> getReadyForPickupOrders() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db
        .collection('orders')
        .where('orderStatus', isEqualTo: OrderStatus.readyForPickup.value)
        .get();
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  /// Fetches orders assigned to [deliveryPersonId] plus ready-for-pickup orders.
  ///
  /// Delivery staff need ready orders to accept new deliveries, and their own
  /// assigned orders to complete them. Other orders are not loaded.
  Future<List<OrderModel>> getOrdersForDeliveryPerson(
    String deliveryPersonId,
  ) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final deliveries = await getDeliveriesForPerson(deliveryPersonId);
    final orderIds = deliveries
        .map((delivery) => delivery.orderId)
        .where((id) => id.isNotEmpty)
        .toSet();

    final byId = <String, OrderModel>{};
    for (final orderId in orderIds) {
      final snapshot = await db.collection('orders').doc(orderId).get();
      final data = snapshot.data();
      if (snapshot.exists && data != null) {
        byId[orderId] = OrderModel.fromMap(data, documentId: snapshot.id);
      }
    }

    final readyOrders = await getReadyForPickupOrders();
    for (final order in readyOrders) {
      byId[order.orderId] = order;
    }

    final orders = byId.values.toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  /// Watches orders assigned to a delivery person and ready-for-pickup orders.
  ///
  /// The stream only reads the driver's own deliveries and the order documents
  /// linked to them. It also reads ready-for-pickup orders for the Available
  /// tab. Other orders are not read.
  Stream<List<OrderModel>> watchOrdersForDeliveryPerson(
    String deliveryPersonId,
  ) {
    if (!AppConfig.useFirebase || _firestore == null) {
      return const Stream<List<OrderModel>>.empty();
    }

    late StreamController<List<OrderModel>> controller;
    final orderSubscriptions = <String, StreamSubscription<OrderModel?>>{};
    final assignedOrders = <String, OrderModel>{};
    var readyOrders = const <OrderModel>[];
    StreamSubscription<List<OrderModel>>? readySubscription;
    StreamSubscription<List<DeliveryModel>>? deliveriesSubscription;
    var stopped = false;

    Future<void> cleanup() async {
      if (stopped) return;
      stopped = true;
      final subscriptions = <StreamSubscription<Object?>>[
        if (readySubscription != null) readySubscription!,
        if (deliveriesSubscription != null) deliveriesSubscription!,
        ...orderSubscriptions.values,
      ];
      readySubscription = null;
      deliveriesSubscription = null;
      orderSubscriptions.clear();
      assignedOrders.clear();
      readyOrders = const <OrderModel>[];
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    }

    void emit() {
      if (stopped || controller.isClosed) return;
      controller.add(
        combineDeliveryOrders(
          readyOrders: readyOrders,
          assignedOrders: assignedOrders.values,
        ),
      );
    }

    void reportError(Object error, StackTrace stackTrace) {
      if (stopped || controller.isClosed) return;
      controller.addError(error, stackTrace);
      unawaited(controller.close());
      unawaited(cleanup());
    }

    void syncAssignedOrders(List<DeliveryModel> deliveries) {
      if (stopped) return;
      final activeOrderIds = deliveries
          .map((delivery) => delivery.orderId)
          .where((orderId) => orderId.isNotEmpty)
          .toSet();

      final removedIds = orderSubscriptions.keys
          .where((orderId) => !activeOrderIds.contains(orderId))
          .toList();
      for (final orderId in removedIds) {
        final subscription = orderSubscriptions.remove(orderId);
        assignedOrders.remove(orderId);
        if (subscription != null) {
          unawaited(subscription.cancel());
        }
      }

      for (final orderId in activeOrderIds) {
        if (orderSubscriptions.containsKey(orderId)) continue;
        orderSubscriptions[orderId] = watchOrder(orderId).listen(
          (order) {
            if (stopped) return;
            if (order == null) {
              assignedOrders.remove(orderId);
            } else {
              assignedOrders[orderId] = order;
            }
            emit();
          },
          onError: reportError,
        );
      }
    }

    controller = StreamController<List<OrderModel>>(
      onListen: () {
        readySubscription = watchReadyForPickupOrders().listen(
          (orders) {
            if (stopped) return;
            readyOrders = orders;
            emit();
          },
          onError: reportError,
        );
        deliveriesSubscription =
            watchDeliveriesForPerson(deliveryPersonId).listen(
          (deliveries) {
            if (stopped) return;
            syncAssignedOrders(deliveries);
            emit();
          },
          onError: reportError,
        );
      },
      onCancel: cleanup,
    );
    return controller.stream;
  }

  /// Watches ready-for-pickup orders for delivery staff.
  Stream<List<OrderModel>> watchReadyForPickupOrders() {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<OrderModel>>.empty();
    }

    return db
        .collection('orders')
        .where(
          'orderStatus',
          isEqualTo: OrderStatus.readyForPickup.value,
        )
        .snapshots()
        .map(_ordersFromSnapshot);
  }

  /// Watches one order document. Used only for a driver's assigned order IDs.
  Stream<OrderModel?> watchOrder(String orderId) {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<OrderModel?>.empty();
    }

    return db.collection('orders').doc(orderId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return OrderModel.fromMap(data, documentId: snapshot.id);
    });
  }

  /// Combines delivery order sources without duplicate order IDs.
  ///
  /// Assigned order data wins over ready-for-pickup data because it has the
  /// newer status.
  static List<OrderModel> combineDeliveryOrders({
    required Iterable<OrderModel> readyOrders,
    required Iterable<OrderModel> assignedOrders,
  }) {
    final byId = <String, OrderModel>{};
    for (final order in readyOrders) {
      if (order.orderId.isEmpty) continue;
      byId[order.orderId] = order;
    }
    for (final order in assignedOrders) {
      if (order.orderId.isEmpty) continue;
      byId[order.orderId] = order;
    }
    final orders = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  /// Updates an order's tracking status in Firestore.
  Future<void> updateOrderStatus(
    String orderId,
    OrderStatus orderStatus,
  ) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db.collection('orders').doc(orderId).update({
      'orderStatus': orderStatus.value,
    });
  }

  /// Fetches all reviews from the `reviews` Firestore collection.
  Future<List<ReviewModel>> getReviews() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('reviews').get();
    final reviews = snapshot.docs
        .map((doc) => ReviewModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
    reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reviews;
  }

  /// Watches all reviews from the `reviews` Firestore collection.
  Stream<List<ReviewModel>> watchReviews() {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<ReviewModel>>.empty();
    }

    return db.collection('reviews').snapshots().map((snapshot) {
      final reviews = snapshot.docs
          .map((doc) => ReviewModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews;
    });
  }

  /// Saves a customer review in the `reviews` Firestore collection.
  Future<void> createReview(ReviewModel review) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db.collection('reviews').doc(review.reviewId).set(review.toMap());
  }

  /// Fetches all orders (used by restaurant admin and delivery dashboards).
  Future<List<OrderModel>> getAllOrders() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('orders').get();
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  /// Watches all orders for a restaurant administrator.
  Stream<List<OrderModel>> watchAllOrders() {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<OrderModel>>.empty();
    }

    return db.collection('orders').snapshots().map(_ordersFromSnapshot);
  }

  /// Updates restaurant details in Firestore.
  Future<void> saveRestaurant(RestaurantModel restaurant) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db
        .collection('restaurants')
        .doc(restaurant.restaurantId)
        .set(restaurant.toMap());
  }

  /// Creates or updates a food category in Firestore.
  Future<void> saveCategory(CategoryModel category) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db
        .collection('categories')
        .doc(category.categoryId)
        .set(category.toMap());
  }

  /// Creates or updates a food item in Firestore.
  Future<void> saveFood(FoodModel food) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db.collection('foods').doc(food.foodId).set(food.toMap());
  }

  /// Deletes a food item from Firestore.
  Future<void> deleteFood(String foodId) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db.collection('foods').doc(foodId).delete();
  }

  /// Fetches delivery assignments from Firestore.
  Future<List<DeliveryModel>> getDeliveries() async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db.collection('deliveries').get();
    return snapshot.docs
        .map((doc) => DeliveryModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Watches all delivery assignments for a restaurant administrator.
  Stream<List<DeliveryModel>> watchAllDeliveries() {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<DeliveryModel>>.empty();
    }

    return db.collection('deliveries').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => DeliveryModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
    });
  }

  /// Watches delivery assignments for one delivery person only.
  Stream<List<DeliveryModel>> watchDeliveriesForPerson(
    String deliveryPersonId,
  ) {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) {
      return const Stream<List<DeliveryModel>>.empty();
    }

    return db
        .collection('deliveries')
        .where('deliveryPersonId', isEqualTo: deliveryPersonId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => DeliveryModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
    });
  }

  /// Fetches delivery assignments for one delivery person only.
  Future<List<DeliveryModel>> getDeliveriesForPerson(
    String deliveryPersonId,
  ) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return const [];

    final snapshot = await db
        .collection('deliveries')
        .where('deliveryPersonId', isEqualTo: deliveryPersonId)
        .get();
    return snapshot.docs
        .map((doc) => DeliveryModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Creates or updates a delivery assignment in Firestore.
  Future<void> saveDelivery(DeliveryModel delivery) async {
    final db = _firestore;
    if (!AppConfig.useFirebase || db == null) return;
    await db
        .collection('deliveries')
        .doc(delivery.deliveryId)
        .set(delivery.toMap());
  }

  List<OrderModel> _ordersFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }
}
