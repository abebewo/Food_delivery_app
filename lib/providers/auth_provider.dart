import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/app_config.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Auth states the UI can react to.
enum AuthStatus {
  unknown,
  authenticated,
  unauthenticated,
}

/// Holds the signed-in user and exposes auth actions to the UI.
///
/// `ChangeNotifier` + Provider means:
/// 1. This class stores state (`user`, `isLoading`, `errorMessage`).
/// 2. When state changes, it calls `notifyListeners()`.
/// 3. Widgets that `watch` / `listen` rebuild automatically.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<UserModel?>? _authSubscription;
  bool _initialized = false;
  bool _disposed = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _user != null;

  /// Called once at app start to restore an existing session.
  ///
  /// It listens to auth changes so sign-in, sign-out, and account switches
  /// update the UI. A second call does nothing, so there is only one listener.
  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    _setLoading(true);

    final firstEvent = Completer<void>();
    final previousSubscription = _authSubscription;
    if (previousSubscription != null) {
      await previousSubscription.cancel();
      if (_disposed) return;
    }
    _authSubscription = _authService.watchAuthState().listen(
      (profile) {
        if (_disposed) return;
        _errorMessage = null;
        _applyAuthUser(profile);
        _isLoading = false;
        notifyListeners();
        _completeQuietly(firstEvent);
      },
      onError: (Object error) {
        if (_disposed) return;
        _user = null;
        _status = AuthStatus.unauthenticated;
        _errorMessage = _authErrorMessage(error);
        _isLoading = false;
        notifyListeners();
        _completeQuietly(firstEvent);
      },
      onDone: () {
        if (_disposed) return;
        if (_status == AuthStatus.unknown) {
          _status = AuthStatus.unauthenticated;
          _isLoading = false;
          notifyListeners();
        }
        _completeQuietly(firstEvent);
      },
    );

    await firstEvent.future;
  }

  void _applyAuthUser(UserModel? profile) {
    final nextStatus = profile == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    _user = profile;
    _status = nextStatus;
  }

  void _completeQuietly(Completer<void> completer) {
    if (!completer.isCompleted) completer.complete();
  }

  String _authErrorMessage(Object error) {
    if (error is AuthException) return error.message;
    return 'Could not check your sign-in status. Please try again.';
  }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    _authSubscription = null;
    super.dispose();
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _user = await _authService.register(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      );
      _status = AuthStatus.authenticated;
    });
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _user = await _authService.login(email: email, password: password);
      _status = AuthStatus.authenticated;
    });
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authService.logout();
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = null;
    } on AuthException catch (error) {
      _errorMessage = error.message;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    return _runAuthAction(() async {
      await _authService.sendPasswordResetEmail(email);
    }, markAuthenticated: false);
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    final current = _user;
    if (current == null) {
      _errorMessage = 'You must be signed in to update your profile.';
      notifyListeners();
      return false;
    }

    return _runAuthAction(() async {
      final updated = current.copyWith(
        fullName: fullName.trim(),
        phone: phone.trim(),
      );
      _user = await _authService.updateProfile(updated);
    });
  }

  /// Returns true when the signed-in customer saved this restaurant.
  bool isFavorite(String restaurantId) {
    final current = _user;
    if (current == null) return false;
    return current.favoriteRestaurantIds.contains(restaurantId);
  }

  /// Returns the customer's default delivery address text, if any.
  String? get defaultAddressText {
    final addresses = _user?.addresses ?? const [];
    if (addresses.isEmpty) return null;
    for (final address in addresses) {
      if (address.isDefault && address.fullAddress.trim().isNotEmpty) {
        return address.fullAddress.trim();
      }
    }
    return addresses.first.fullAddress.trim().isEmpty
        ? null
        : addresses.first.fullAddress.trim();
  }

  /// Adds or removes a restaurant ID from the user's favorites list.
  ///
  /// Uses an optimistic update so tapping the heart icon feels instant.
  Future<bool> toggleFavoriteRestaurant(String restaurantId) async {
    final current = _user;
    if (current == null) {
      _errorMessage = 'Please sign in to save favorite restaurants.';
      notifyListeners();
      return false;
    }

    final updatedFavorites = List<String>.from(current.favoriteRestaurantIds);
    final added = !updatedFavorites.contains(restaurantId);
    if (added) {
      updatedFavorites.add(restaurantId);
    } else {
      updatedFavorites.remove(restaurantId);
    }

    final updatedUser = current.copyWith(
      favoriteRestaurantIds: updatedFavorites,
    );
    _user = updatedUser;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.updateProfile(updatedUser);
      notifyListeners();
      return added;
    } on AuthException catch (error) {
      _user = current;
      _errorMessage = error.message;
      notifyListeners();
      return !added;
    } catch (error) {
      _user = current;
      _errorMessage = 'Could not update favorites: $error';
      notifyListeners();
      return !added;
    }
  }

  /// Updates (or adds) the customer's default delivery address.
  Future<bool> setDefaultDeliveryAddress(
    String fullAddress, {
    String label = 'Delivery',
  }) async {
    final trimmed = fullAddress.trim();
    final current = _user;
    if (current == null || trimmed.isEmpty) return false;

    final updatedAddresses = current.addresses
        .map((address) => address.copyWith(isDefault: false))
        .toList();

    final existingIndex = updatedAddresses.indexWhere(
      (address) => address.fullAddress.toLowerCase() == trimmed.toLowerCase(),
    );

    if (existingIndex >= 0) {
      updatedAddresses[existingIndex] =
          updatedAddresses[existingIndex].copyWith(isDefault: true);
    } else {
      updatedAddresses.insert(
        0,
        AddressModel(
          id: 'addr_${DateTime.now().millisecondsSinceEpoch}',
          label: label,
          fullAddress: trimmed,
          isDefault: true,
        ),
      );
    }

    final updatedUser = current.copyWith(addresses: updatedAddresses);
    _user = updatedUser;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.updateProfile(updatedUser);
      notifyListeners();
      return true;
    } on AuthException catch (error) {
      _user = current;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (error) {
      _user = current;
      _errorMessage = 'Could not save address: $error';
      notifyListeners();
      return false;
    }
  }

  /// Switches the signed-in user's role **only in local demo mode**.
  ///
  /// In production Firebase mode, roles are controlled exclusively in Firestore
  /// by administrators and cannot be changed from the client app.
  Future<bool> setDemoRole(UserRole role) async {
    if (AppConfig.useFirebase) {
      _errorMessage = 'Roles cannot be changed from the app in cloud mode.';
      notifyListeners();
      return false;
    }

    final current = _user;
    if (current == null || current.role == role) return false;

    final updated = current.copyWith(role: role);
    _user = updated;
    notifyListeners();

    try {
      _user = await _authService.updateProfile(updated);
      notifyListeners();
      return true;
    } catch (_) {
      _user = current;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runAuthAction(
    Future<void> Function() action, {
    bool markAuthenticated = true,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await action();
      if (!markAuthenticated) {
        // Password reset does not change session state.
      }
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (error) {
      _errorMessage = 'Unexpected error: $error';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (!_disposed) notifyListeners();
  }
}
