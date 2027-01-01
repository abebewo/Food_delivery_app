import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_config.dart';
import '../models/delivery_model.dart';
import '../services/database_service.dart';

/// Manages delivery person assignments and live delivery location updates.
class DeliveryProvider extends ChangeNotifier {
  DeliveryProvider({
    DatabaseService? databaseService,
    this.persistLocally = true,
  }) : _databaseService = databaseService ?? DatabaseService();

  final DatabaseService _databaseService;
  final bool persistLocally;

  final List<DeliveryModel> _deliveries = [];
  bool _isLoading = false;
  int _loadVersion = 0;

  List<DeliveryModel> get deliveries => List.unmodifiable(_deliveries);
  bool get isLoading => _isLoading;

  Future<void> loadDeliveries() {
    return _loadDeliveries(() => _databaseService.getDeliveries());
  }

  /// Loads all deliveries for a restaurant administrator.
  Future<void> loadAllDeliveries() {
    return _loadDeliveries(() => _databaseService.getDeliveries());
  }

  /// Loads only deliveries assigned to [deliveryPersonId] in Firebase mode.
  Future<void> loadDeliveriesForPerson(String deliveryPersonId) {
    return _loadDeliveries(
      () => _databaseService.getDeliveriesForPerson(deliveryPersonId),
    );
  }

  /// Clears all deliveries and ignores any load that is still in progress.
  void clear() {
    _loadVersion++;
    if (_deliveries.isEmpty && !_isLoading) return;
    _deliveries.clear();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadDeliveries(
    Future<List<DeliveryModel>> Function() loadRemote,
  ) async {
    final requestId = ++_loadVersion;
    _isLoading = true;
    notifyListeners();

    try {
      List<DeliveryModel>? loaded;
      if (AppConfig.useFirebase) {
        loaded = await loadRemote();
      } else if (persistLocally) {
        loaded = await _loadLocalDeliveries();
      }
      if (requestId != _loadVersion) return;
      if (loaded != null) {
        _deliveries
          ..clear()
          ..addAll(loaded);
      }
    } catch (_) {
      // Keep running with in-memory list if storage is unavailable.
    } finally {
      if (requestId == _loadVersion) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Finds the delivery record linked to [orderId], if already assigned.
  DeliveryModel? deliveryForOrder(String orderId) {
    for (final delivery in _deliveries) {
      if (delivery.orderId == orderId) return delivery;
    }
    return null;
  }

  /// All deliveries assigned to [deliveryPersonId].
  List<DeliveryModel> deliveriesForPerson(String deliveryPersonId) {
    return _deliveries
        .where((delivery) => delivery.deliveryPersonId == deliveryPersonId)
        .toList();
  }

  /// Assigns an order to a delivery person.
  Future<DeliveryModel> acceptAssignment({
    required String orderId,
    required String deliveryPersonId,
    String initialLocation = 'Heading to restaurant',
  }) async {
    final existing = deliveryForOrder(orderId);
    final delivery = existing != null
        ? existing.copyWith(
            currentLocation: initialLocation,
            deliveryStatus: DeliveryStatus.assigned,
          )
        : DeliveryModel(
            deliveryId:
                'DEL-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}',
            orderId: orderId,
            deliveryPersonId: deliveryPersonId,
            currentLocation: initialLocation,
            deliveryStatus: DeliveryStatus.assigned,
          );

    await _upsert(delivery);
    return delivery;
  }

  /// Updates a delivery's status and/or current location description.
  Future<void> updateDelivery({
    required String deliveryId,
    DeliveryStatus? status,
    String? currentLocation,
  }) async {
    final index = _deliveries.indexWhere((d) => d.deliveryId == deliveryId);
    if (index < 0) return;

    final updated = _deliveries[index].copyWith(
      deliveryStatus: status,
      currentLocation: currentLocation?.trim().isNotEmpty == true
          ? currentLocation!.trim()
          : null,
    );
    await _upsert(updated);
  }

  Future<void> _upsert(DeliveryModel delivery) async {
    final index = _deliveries.indexWhere(
      (d) => d.deliveryId == delivery.deliveryId,
    );
    if (index >= 0) {
      _deliveries[index] = delivery;
    } else {
      _deliveries.insert(0, delivery);
    }
    notifyListeners();

    if (AppConfig.useFirebase) {
      await _databaseService.saveDelivery(delivery);
    } else if (persistLocally) {
      await _saveLocalDeliveries();
    }
  }

  Future<List<DeliveryModel>> _loadLocalDeliveries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConfig.localDeliveriesKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map>()
        .map((item) => DeliveryModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> _saveLocalDeliveries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw =
        jsonEncode(_deliveries.map((delivery) => delivery.toMap()).toList());
    await prefs.setString(AppConfig.localDeliveriesKey, raw);
  }
}
