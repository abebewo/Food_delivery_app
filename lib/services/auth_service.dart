import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_config.dart';
import '../models/user_model.dart';
import 'database_service.dart';

/// Friendly error thrown to the UI layer.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Handles register, login, logout, password reset, and profile updates.
///
/// A **service** talks to the outside world (Firebase, SharedPreferences).
/// Screens should not call Firebase directly — they call this service
/// (usually through [AuthProvider]).
class AuthService {
  AuthService({
    this._firebaseAuth,
    DatabaseService? databaseService,
  }) : _databaseService = databaseService ?? DatabaseService();

  final FirebaseAuth? _firebaseAuth;
  final DatabaseService _databaseService;

  FirebaseAuth get _auth {
    final auth = _firebaseAuth ??
        (AppConfig.useFirebase ? FirebaseAuth.instance : null);
    if (auth == null) {
      throw AuthException('Firebase Auth is not available.');
    }
    return auth;
  }

  /// Creates an account and profile for a new customer.
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    UserRole role = UserRole.customer,
  }) async {
    if (AppConfig.useFirebase) {
      return _registerWithFirebase(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        role: role,
      );
    }
    return _registerLocally(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      role: role,
    );
  }

  /// Signs in with email and password.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    if (AppConfig.useFirebase) {
      return _loginWithFirebase(email: email, password: password);
    }
    return _loginLocally(email: email, password: password);
  }

  Future<void> logout() async {
    if (AppConfig.useFirebase) {
      await _auth.signOut();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.localSessionUserIdKey);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    if (AppConfig.useFirebase) {
      try {
        await _auth.sendPasswordResetEmail(email: email.trim());
      } on FirebaseAuthException catch (error) {
        throw AuthException(_mapFirebaseError(error.code));
      }
      return;
    }

    // Local demo: verify the email exists, then pretend an email was sent.
    final users = await _loadLocalUsers();
    final exists = users.any(
      (user) =>
          (user['email'] as String).toLowerCase() == email.trim().toLowerCase(),
    );
    if (!exists) {
      throw AuthException('No account found with that email.');
    }
  }

  /// Returns the currently signed-in user profile, or null.
  Future<UserModel?> currentUser() async {
    if (AppConfig.useFirebase) {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) return null;
      return _loadFirebaseProfile(firebaseUser);
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(AppConfig.localSessionUserIdKey);
    if (userId == null) return null;
    return _findLocalUserById(userId);
  }

  /// Emits the signed-in user profile, or null when signed out.
  ///
  /// In Firebase mode this follows [FirebaseAuth.authStateChanges]. Every
  /// auth change loads the profile from Firestore. In local demo mode this
  /// restores the session from SharedPreferences once.
  Stream<UserModel?> watchAuthState() {
    if (!AppConfig.useFirebase) {
      return Stream<UserModel?>.fromFuture(currentUser());
    }

    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _loadFirebaseProfile(firebaseUser);
    });
  }

  Future<UserModel> _loadFirebaseProfile(User firebaseUser) async {
    try {
      final profile = await _databaseService.getUser(firebaseUser.uid);
      if (profile != null) return profile;
    } catch (_) {
      throw AuthException(
        'Could not load your profile. Check your connection and try again.',
      );
    }

    return UserModel(
      userId: firebaseUser.uid,
      fullName: firebaseUser.displayName ?? 'User',
      email: firebaseUser.email ?? '',
      phone: firebaseUser.phoneNumber ?? '',
    );
  }

  Future<UserModel> updateProfile(UserModel user) async {
    if (AppConfig.useFirebase) {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser != null) {
        await firebaseUser.updateDisplayName(user.fullName);
      }
      await _databaseService.updateUser(user);
      return user;
    }

    final prefs = await SharedPreferences.getInstance();
    final users = await _loadLocalUsers();
    final index = users.indexWhere((item) => item['userId'] == user.userId);
    if (index < 0) {
      throw AuthException('User profile not found.');
    }

    final passwordHash = users[index]['passwordHash'] as String;
    users[index] = {
      ...user.toMap(),
      'passwordHash': passwordHash,
    };
    await prefs.setString(AppConfig.localUsersKey, jsonEncode(users));
    return user;
  }

  // ---------------------------------------------------------------------------
  // Firebase implementations
  // ---------------------------------------------------------------------------

  Future<UserModel> _registerWithFirebase({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AuthException('Could not create account. Please try again.');
      }

      await firebaseUser.updateDisplayName(fullName.trim());

      final profile = UserModel(
        userId: firebaseUser.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: role,
      );
      await _databaseService.createUser(profile);
      return profile;
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error.code));
    }
  }

  Future<UserModel> _loginWithFirebase({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AuthException('Login failed. Please try again.');
      }

      final profile = await _databaseService.getUser(firebaseUser.uid);
      if (profile != null) return profile;

      return UserModel(
        userId: firebaseUser.uid,
        fullName: firebaseUser.displayName ?? 'User',
        email: firebaseUser.email ?? email.trim(),
        phone: firebaseUser.phoneNumber ?? '',
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error.code));
    }
  }

  // ---------------------------------------------------------------------------
  // Local demo implementations (SharedPreferences)
  // ---------------------------------------------------------------------------

  Future<UserModel> _registerLocally({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = await _loadLocalUsers();
    final normalizedEmail = email.trim().toLowerCase();

    final exists = users.any(
      (user) => (user['email'] as String).toLowerCase() == normalizedEmail,
    );
    if (exists) {
      throw AuthException('An account with this email already exists.');
    }

    final userId = DateTime.now().millisecondsSinceEpoch.toString();
    final profile = UserModel(
      userId: userId,
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: role,
    );

    users.add({
      ...profile.toMap(),
      'passwordHash': _hashPassword(password),
    });

    await prefs.setString(AppConfig.localUsersKey, jsonEncode(users));
    await prefs.setString(AppConfig.localSessionUserIdKey, userId);
    return profile;
  }

  Future<UserModel> _loginLocally({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = await _loadLocalUsers();
    final normalizedEmail = email.trim().toLowerCase();
    final passwordHash = _hashPassword(password);

    Map<String, dynamic>? match;
    for (final user in users) {
      if ((user['email'] as String).toLowerCase() == normalizedEmail &&
          user['passwordHash'] == passwordHash) {
        match = user;
        break;
      }
    }

    if (match == null) {
      throw AuthException('Incorrect email or password.');
    }

    final profile = UserModel.fromMap(match);
    await prefs.setString(AppConfig.localSessionUserIdKey, profile.userId);
    return profile;
  }

  Future<List<Map<String, dynamic>>> _loadLocalUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConfig.localUsersKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<UserModel?> _findLocalUserById(String userId) async {
    final users = await _loadLocalUsers();
    for (final user in users) {
      if (user['userId'] == userId) {
        return UserModel.fromMap(user);
      }
    }
    return null;
  }

  String _hashPassword(String password) {
    // Demo-only hashing. Firebase Auth stores passwords securely for you
    // when useFirebase is true — never roll your own password storage in
    // production.
    final bytes = utf8.encode('foodexpress_local_salt|$password');
    return sha256.convert(bytes).toString();
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
