/// Lifecycle states for a delivery assignment.
enum DeliveryStatus {
  assigned('assigned', 'Assigned'),
  pickedUp('pickedUp', 'Picked Up'),
  onTheWay('onTheWay', 'Out for Delivery'),
  delivered('delivered', 'Delivered');

  const DeliveryStatus(this.value, this.label);

  final String value;
  final String label;

  static DeliveryStatus fromString(String? raw) {
    for (final status in DeliveryStatus.values) {
      if (status.value == raw || status.label == raw) return status;
    }
    return DeliveryStatus.assigned;
  }
}

/// Represents a delivery assignment linked to an order.
///
/// Matches the Firestore `deliveries` collection:
/// - deliveryId
/// - orderId
/// - deliveryPersonId
/// - currentLocation
/// - deliveryStatus
class DeliveryModel {
  const DeliveryModel({
    required this.deliveryId,
    required this.orderId,
    required this.deliveryPersonId,
    required this.currentLocation,
    required this.deliveryStatus,
  });

  final String deliveryId;
  final String orderId;
  final String deliveryPersonId;
  final String currentLocation;
  final DeliveryStatus deliveryStatus;

  DeliveryModel copyWith({
    String? currentLocation,
    DeliveryStatus? deliveryStatus,
  }) {
    return DeliveryModel(
      deliveryId: deliveryId,
      orderId: orderId,
      deliveryPersonId: deliveryPersonId,
      currentLocation: currentLocation ?? this.currentLocation,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'deliveryId': deliveryId,
      'orderId': orderId,
      'deliveryPersonId': deliveryPersonId,
      'currentLocation': currentLocation,
      'deliveryStatus': deliveryStatus.value,
    };
  }

  factory DeliveryModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return DeliveryModel(
      deliveryId: (map['deliveryId'] as String?)?.isNotEmpty == true
          ? map['deliveryId'] as String
          : (documentId ?? ''),
      orderId: map['orderId'] as String? ?? '',
      deliveryPersonId: map['deliveryPersonId'] as String? ?? '',
      currentLocation: map['currentLocation'] as String? ?? 'At restaurant',
      deliveryStatus:
          DeliveryStatus.fromString(map['deliveryStatus'] as String?),
    );
  }
}
