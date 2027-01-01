import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:food_delivery_app/core/constants/app_config.dart';
import 'package:food_delivery_app/models/user_model.dart';
import 'package:food_delivery_app/providers/auth_provider.dart';
import 'package:food_delivery_app/services/auth_service.dart';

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
}
