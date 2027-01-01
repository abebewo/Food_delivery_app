import 'package:cloud_firestore/cloud_firestore.dart';

/// All six order progress statuses required by the app spec, plus `rejected`
/// when a restaurant administrator declines an incoming order.
enum OrderStatus {
  orderPlaced('orderPlaced', 'Order Placed'),
  orderAccepted('orderAccepted', 'Order Accepted'),
  preparingFood('preparingFood', 'Preparing Food'),
  readyForPickup('readyForPickup', 'Ready for Pickup'),
  outForDelivery('outForDelivery', 'Out for Delivery'),
  delivered('delivered', 'Delivered'),
  rejected('rejected', 'Rejected');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  /// Linear 6-step tracking flow shown on the order timeline.
  static const List<OrderStatus> trackingSteps = [
    OrderStatus.orderPlaced,
    OrderStatus.orderAccepted,
    OrderStatus.preparingFood,
    OrderStatus.readyForPickup,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  /// Position in the 6-step tracking stepper (0..5), or -1 if rejected.
  int get stepIndex => trackingSteps.indexOf(this);

  bool get isCompleted => this == OrderStatus.delivered;
  bool get isRejected => this == OrderStatus.rejected;
  bool get isClosed => isCompleted || isRejected;

  static OrderStatus fromString(String? raw) {
    for (final status in OrderStatus.values) {
      if (status.value == raw || status.label == raw) return status;
    }
    return OrderStatus.orderPlaced;
  }
}

/// Payment methods supported initially.
enum PaymentMethod {
  cashOnDelivery(
    'cash_on_delivery',
    'Cash on Delivery',
    'Pay with cash when your meal arrives.',
  ),
  simulatedOnline(
    'online_simulated',
    'Simulated Online Payment',
    'Instant demo payment (no real card charged).',
  );

  const PaymentMethod(this.value, this.label, this.description);

  final String value;
  final String label;
  final String description;

  static PaymentMethod fromString(String? raw) {
    for (final method in PaymentMethod.values) {
      if (method.value == raw || method.label == raw) return method;
    }
    return PaymentMethod.cashOnDelivery;
  }
}

enum PaymentStatus {
  pending('pending', 'Pending'),
  paid('paid', 'Paid');

  const PaymentStatus(this.value, this.label);

  final String value;
  final String label;

  static PaymentStatus fromString(String? raw) {
    if (raw == 'paid' || raw == 'Paid') return PaymentStatus.paid;
    return PaymentStatus.pending;
  }
}

/// Snapshot of a single food item at the time an order was placed.
///
/// Storing the name and unit price inside the order ensures old receipts
/// never change if a restaurant edits prices later.
class OrderItemModel {
  const OrderItemModel({
    required this.foodId,
    required this.foodName,
    required this.unitPrice,
    required this.quantity,
  });

  final String foodId;
  final String foodName;
  final double unitPrice;
  final int quantity;

  double get lineTotal => unitPrice * quantity;

  String get formattedLineTotal => '\$${lineTotal.toStringAsFixed(2)}';

  Map<String, dynamic> toMap() {
    return {
      'foodId': foodId,
      'foodName': foodName,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'lineTotal': lineTotal,
    };
  }

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      foodId: map['foodId'] as String? ?? '',
      foodName: map['foodName'] as String? ?? 'Food Item',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Represents a placed customer order.
///
/// Matches the Firestore `orders` collection:
/// - orderId
/// - customerId
/// - restaurantId
/// - foodItems
/// - deliveryAddress
/// - subtotal
/// - deliveryFee
/// - totalAmount
/// - paymentMethod
/// - paymentStatus
/// - orderStatus
/// - createdAt
class OrderModel {
  const OrderModel({
    required this.orderId,
    required this.customerId,
    required this.restaurantId,
    required this.restaurantName,
    required this.foodItems,
    required this.deliveryAddress,
    required this.customerName,
    required this.customerPhone,
    required this.subtotal,
    required this.deliveryFee,
    required this.totalAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderStatus,
    required this.createdAt,
    this.notes = '',
  });

  final String orderId;
  final String customerId;
  final String restaurantId;
  final String restaurantName;
  final List<OrderItemModel> foodItems;
  final String deliveryAddress;
  final String customerName;
  final String customerPhone;
  final double subtotal;
  final double deliveryFee;
  final double totalAmount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final OrderStatus orderStatus;
  final DateTime createdAt;
  final String notes;

  int get totalItemCount =>
      foodItems.fold(0, (total, item) => total + item.quantity);

  String get formattedSubtotal => '\$${subtotal.toStringAsFixed(2)}';
  String get formattedDeliveryFee => deliveryFee <= 0
      ? 'Free delivery'
      : '\$${deliveryFee.toStringAsFixed(2)}';
  String get formattedTotal => '\$${totalAmount.toStringAsFixed(2)}';

  OrderModel copyWith({
    OrderStatus? orderStatus,
    PaymentStatus? paymentStatus,
  }) {
    return OrderModel(
      orderId: orderId,
      customerId: customerId,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      foodItems: foodItems,
      deliveryAddress: deliveryAddress,
      customerName: customerName,
      customerPhone: customerPhone,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      orderStatus: orderStatus ?? this.orderStatus,
      createdAt: createdAt,
      notes: notes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'customerId': customerId,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'foodItems': foodItems.map((item) => item.toMap()).toList(),
      'deliveryAddress': deliveryAddress,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod.value,
      'paymentStatus': paymentStatus.value,
      'orderStatus': orderStatus.value,
      'createdAt': createdAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory OrderModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawItems = (map['foodItems'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => OrderItemModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final rawDate = map['createdAt'];
    DateTime parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return OrderModel(
      orderId: (map['orderId'] as String?)?.isNotEmpty == true
          ? map['orderId'] as String
          : (documentId ?? ''),
      customerId: map['customerId'] as String? ?? '',
      restaurantId: map['restaurantId'] as String? ?? '',
      restaurantName: map['restaurantName'] as String? ?? 'Restaurant',
      foodItems: rawItems,
      deliveryAddress: map['deliveryAddress'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: PaymentMethod.fromString(map['paymentMethod'] as String?),
      paymentStatus: PaymentStatus.fromString(map['paymentStatus'] as String?),
      orderStatus: OrderStatus.fromString(map['orderStatus'] as String?),
      createdAt: parsedDate,
      notes: map['notes'] as String? ?? '',
    );
  }
}
