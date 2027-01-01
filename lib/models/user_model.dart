/// Roles supported by FoodExpress.
///
/// Stored in Firestore as a string (e.g. `"customer"`).
enum UserRole {
  customer,
  restaurantAdmin,
  deliveryPerson;

  String get firestoreValue {
    switch (this) {
      case UserRole.customer:
        return 'customer';
      case UserRole.restaurantAdmin:
        return 'restaurantAdmin';
      case UserRole.deliveryPerson:
        return 'deliveryPerson';
    }
  }

  static UserRole fromString(String? value) {
    switch (value) {
      case 'restaurantAdmin':
        return UserRole.restaurantAdmin;
      case 'deliveryPerson':
        return UserRole.deliveryPerson;
      case 'customer':
      default:
        return UserRole.customer;
    }
  }

  String get label {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.restaurantAdmin:
        return 'Restaurant Admin';
      case UserRole.deliveryPerson:
        return 'Delivery Person';
    }
  }
}

/// One saved delivery address for a customer.
class AddressModel {
  const AddressModel({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String fullAddress;
  final bool isDefault;

  AddressModel copyWith({
    String? id,
    String? label,
    String? fullAddress,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'fullAddress': fullAddress,
      'isDefault': isDefault,
    };
  }

  factory AddressModel.fromMap(Map<String, dynamic> map) {
    return AddressModel(
      id: map['id'] as String? ?? '',
      label: map['label'] as String? ?? 'Home',
      fullAddress: map['fullAddress'] as String? ?? '',
      isDefault: map['isDefault'] as bool? ?? false,
    );
  }
}

/// App user profile (customers, admins, and delivery people).
///
/// A **model** is a plain Dart class that holds data. It does not draw UI.
/// `toMap` / `fromMap` help us save and load data from Firestore or local storage.
class UserModel {
  const UserModel({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.phone,
    this.profileImage,
    this.role = UserRole.customer,
    this.addresses = const [],
    this.favoriteRestaurantIds = const [],
  });

  final String userId;
  final String fullName;
  final String email;
  final String phone;
  final String? profileImage;
  final UserRole role;
  final List<AddressModel> addresses;
  final List<String> favoriteRestaurantIds;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? userId,
    String? fullName,
    String? email,
    String? phone,
    String? profileImage,
    UserRole? role,
    List<AddressModel>? addresses,
    List<String>? favoriteRestaurantIds,
    bool clearProfileImage = false,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profileImage:
          clearProfileImage ? null : (profileImage ?? this.profileImage),
      role: role ?? this.role,
      addresses: addresses ?? this.addresses,
      favoriteRestaurantIds:
          favoriteRestaurantIds ?? this.favoriteRestaurantIds,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'profileImage': profileImage,
      'role': role.firestoreValue,
      'addresses': addresses.map((a) => a.toMap()).toList(),
      'favoriteRestaurantIds': favoriteRestaurantIds,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final addressList = (map['addresses'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => AddressModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final favorites = (map['favoriteRestaurantIds'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();

    return UserModel(
      userId: map['userId'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      profileImage: map['profileImage'] as String?,
      role: UserRole.fromString(map['role'] as String?),
      addresses: addressList,
      favoriteRestaurantIds: favorites,
    );
  }
}
