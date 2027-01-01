import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_config.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../services/database_service.dart';

/// Manages customer orders: placement, persistence, and status updates.
///
/// Works seamlessly in both Firebase mode (`orders` Firestore collection)
/// and local demo mode (`SharedPreferences`).
class OrderProvider extends ChangeNotifier {
  OrderProvider({
    DatabaseService? databaseService,
    this.persistLocally = true,
    this.simulatedPaymentDelay = const Duration(milliseconds: 600),
  }) : _databaseService = databaseService ?? DatabaseService();

  final DatabaseService _databaseService;
  final bool persistLocally;
  final Duration simulatedPaymentDelay;

  final List<OrderModel> _orders = [];
  bool _isLoading = false;
  bool _isPlacingOrder = false;
  String? _errorMessage;
  int _loadVersion = 0;
  StreamSubscription<List<OrderModel>>? _realtimeSubscription;
  String? _realtimeScope;
  int _streamGeneration = 0;
  bool _disposed = false;

  List<OrderModel> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isPlacingOrder => _isPlacingOrder;
  String? get errorMessage => _errorMessage;

  /// Returns orders for a specific customer, newest first.
  List<OrderModel> ordersForCustomer(String customerId) {
    final filtered =
        _orders.where((order) => order.customerId == customerId).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  /// Finds an order by ID, or returns null if missing.
  OrderModel? orderById(String orderId) {
    for (final order in _orders) {
      if (order.orderId == orderId) return order;
    }
    return null;
  }

  /// Active (in-progress) orders for [customerId].
  List<OrderModel> activeOrdersForCustomer(String customerId) {
    return ordersForCustomer(customerId)
        .where((order) => !order.orderStatus.isClosed)
        .toList();
  }

  /// Closed (delivered or rejected) orders for [customerId].
  List<OrderModel> pastOrdersForCustomer(String customerId) {
    return ordersForCustomer(customerId)
        .where((order) => order.orderStatus.isClosed)
        .toList();
  }

  /// Orders belonging to [restaurantId] (used by Restaurant Admin dashboard).
  List<OrderModel> ordersForRestaurant(String restaurantId) {
    final filtered =
        _orders.where((order) => order.restaurantId == restaurantId).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  /// Orders ready to be picked up by delivery personnel.
  List<OrderModel> get readyForDeliveryOrders {
    final list = _orders
        .where((order) => order.orderStatus == OrderStatus.readyForPickup)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Moves an order to the next status in the 6-step tracking lifecycle.
  Future<OrderStatus?> advanceOrderStatus(String orderId) async {
    final current = orderById(orderId);
    if (current == null || current.orderStatus.isClosed) return null;

    final nextIndex = current.orderStatus.stepIndex + 1;
    if (nextIndex < 0 || nextIndex >= OrderStatus.trackingSteps.length) {
      return null;
    }

    final nextStatus = OrderStatus.trackingSteps[nextIndex];
    await updateOrderStatus(orderId, nextStatus);
    return nextStatus;
  }

  /// Rejects an incoming order (admin action).
  Future<void> rejectOrder(String orderId) async {
    await updateOrderStatus(orderId, OrderStatus.rejected);
  }

  /// Loads orders for a customer, or local demo orders when Firebase is off.
  Future<void> loadOrders({String? customerId}) {
    return _loadOrders(
      (customerId == null || customerId.isEmpty)
          ? null
          : () => _databaseService.getOrdersForCustomer(customerId),
    );
  }

  /// Loads all orders for a restaurant administrator.
  Future<void> loadOrdersForAdmin() {
    return _loadOrders(() => _databaseService.getAllOrders());
  }

  /// Loads ready-for-pickup orders and orders assigned to [deliveryPersonId].
  Future<void> loadOrdersForDeliveryPerson(String deliveryPersonId) {
    return _loadOrders(
      () => _databaseService.getOrdersForDeliveryPerson(deliveryPersonId),
    );
  }

  /// Watches only [customerId]'s own orders in Firebase mode.
  void startRealtimeForCustomer(String customerId) {
    if (customerId.isEmpty) return;
    _startRealtime(
      'customer:$customerId',
      () => _databaseService.watchOrdersForCustomer(customerId),
    );
  }

  /// Watches all orders for a restaurant administrator.
  void startRealtimeForAdmin() {
    _startRealtime('admin', () => _databaseService.watchAllOrders());
  }

  /// Watches only [deliveryPersonId]'s orders and ready-for-pickup orders.
  void startRealtimeForDeliveryPerson(String deliveryPersonId) {
    if (deliveryPersonId.isEmpty) return;
    _startRealtime(
      'delivery:$deliveryPersonId',
      () =>
          _databaseService.watchOrdersForDeliveryPerson(deliveryPersonId),
    );
  }

  /// Cancels the live order listener. Does not clear current data.
  void stopRealtime() {
    _cancelRealtime();
  }

  void _startRealtime(
    String scope,
    Stream<List<OrderModel>> Function() createStream,
  ) {
    if (_disposed || !AppConfig.useFirebase) return;
    if (_realtimeScope == scope && _realtimeSubscription != null) return;

    _cancelRealtime();
    final generation = _streamGeneration;
    _realtimeScope = scope;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _realtimeSubscription = createStream().listen(
      (orders) {
        if (_disposed || generation != _streamGeneration) return;
        _orders
          ..clear()
          ..addAll(orders);
        _sortOrders();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_disposed || generation != _streamGeneration) return;
        _isLoading = false;
        _errorMessage =
            'Could not load live orders. Please check your connection.';
        notifyListeners();
      },
      onDone: () {
        if (_disposed || generation != _streamGeneration) return;
        _realtimeSubscription = null;
        if (_isLoading) {
          _isLoading = false;
          notifyListeners();
        }
      },
    );
  }

  void _cancelRealtime() {
    _streamGeneration++;
    final subscription = _realtimeSubscription;
    _realtimeSubscription = null;
    _realtimeScope = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
  }

  /// Clears all orders and ignores any load or stream that is still active.
  void clear() {
    _loadVersion++;
    _cancelRealtime();
    if (_orders.isEmpty && !_isLoading && _errorMessage == null) return;
    _orders.clear();
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _loadOrders(
    Future<List<OrderModel>> Function()? loadRemote,
  ) async {
    if (AppConfig.useFirebase && _realtimeSubscription != null) return;
    final requestId = ++_loadVersion;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      List<OrderModel>? loaded;
      if (AppConfig.useFirebase) {
        loaded = loadRemote == null
            ? const <OrderModel>[]
            : await loadRemote();
      } else if (persistLocally) {
        loaded = await _loadLocalOrders();
      }
      if (requestId != _loadVersion) return;
      if (loaded != null) {
        _orders
          ..clear()
          ..addAll(loaded);
        _sortOrders();
      }
    } catch (error) {
      if (requestId != _loadVersion) return;
      _errorMessage = 'Could not load orders: $error';
    } finally {
      if (requestId == _loadVersion) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Validates, simulates online payment if selected, generates a unique
  /// order ID, and persists the order.
  Future<OrderModel?> placeOrder({
    required String customerId,
    required String customerName,
    required String customerPhone,
    required String restaurantId,
    required String restaurantName,
    required List<CartItemModel> cartItems,
    required String deliveryAddress,
    required double subtotal,
    required double deliveryFee,
    required PaymentMethod paymentMethod,
    String notes = '',
  }) async {
    if (cartItems.isEmpty) {
      _errorMessage = 'Your cart is empty. Add food before placing an order.';
      notifyListeners();
      return null;
    }

    _isPlacingOrder = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (paymentMethod == PaymentMethod.simulatedOnline &&
          simulatedPaymentDelay > Duration.zero) {
        await Future<void>.delayed(simulatedPaymentDelay);
      }

      final now = DateTime.now();
      final order = OrderModel(
        orderId: _generateOrderId(now),
        customerId: customerId,
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        foodItems: cartItems
            .map(
              (item) => OrderItemModel(
                foodId: item.food.foodId,
                foodName: item.food.foodName,
                unitPrice: item.food.price,
                quantity: item.quantity,
              ),
            )
            .toList(),
        deliveryAddress: deliveryAddress.trim(),
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        subtotal: subtotal,
        deliveryFee: deliveryFee,
        totalAmount: subtotal + deliveryFee,
        paymentMethod: paymentMethod,
        paymentStatus: paymentMethod == PaymentMethod.simulatedOnline
            ? PaymentStatus.paid
            : PaymentStatus.pending,
        orderStatus: OrderStatus.orderPlaced,
        createdAt: now,
        notes: notes.trim(),
      );

      if (AppConfig.useFirebase) {
        await _databaseService.createOrder(order);
      }

      _upsertOrder(order);
      if (persistLocally && !AppConfig.useFirebase) {
        await _saveLocalOrders();
      }
      return order;
    } catch (error) {
      _errorMessage = 'Failed to place order: $error';
      return null;
    } finally {
      _isPlacingOrder = false;
      notifyListeners();
    }
  }

  /// Updates an order's tracking status (used in Phases 7 & 9).
  Future<void> updateOrderStatus(
    String orderId,
    OrderStatus newStatus,
  ) async {
    final index = _orders.indexWhere((order) => order.orderId == orderId);
    if (index < 0) return;

    final updated = _orders[index].copyWith(orderStatus: newStatus);
    _orders[index] = updated;
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.updateOrderStatus(orderId, newStatus);
    } else if (persistLocally) {
      await _saveLocalOrders();
    }
  }

  String _generateOrderId(DateTime now) {
    final datePart = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    final random = Random().nextInt(900000) + 100000;
    return 'ORD-$datePart-$random';
  }

  Future<List<OrderModel>> _loadLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConfig.localOrdersKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map>()
        .map((item) => OrderModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> _saveLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_orders.map((order) => order.toMap()).toList());
    await prefs.setString(AppConfig.localOrdersKey, raw);
  }

  void _upsertOrder(OrderModel order) {
    final index = _orders.indexWhere((item) => item.orderId == order.orderId);
    if (index >= 0) {
      _orders[index] = order;
    } else {
      _orders.insert(0, order);
    }
    _sortOrders();
  }

  void _sortOrders() {
    _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRealtime();
    super.dispose();
  }
}
