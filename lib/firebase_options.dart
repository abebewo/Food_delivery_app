// File generated for FoodExpress.
//
// After you create a Firebase project, replace this file by running:
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// Until then, the app starts in **local demo auth** mode (see AppConfig).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Placeholder values intentionally prevent accidental use of real keys.
/// Replace via `flutterfire configure` before enabling cloud auth.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux — '
          'run flutterfire configure.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Placeholder — replace with flutterfire configure output.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'food-delivery-app-demo',
    authDomain: 'food-delivery-app-demo.firebaseapp.com',
    storageBucket: 'food-delivery-app-demo.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'food-delivery-app-demo',
    storageBucket: 'food-delivery-app-demo.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'food-delivery-app-demo',
    storageBucket: 'food-delivery-app-demo.appspot.com',
    iosBundleId: 'com.example.foodDeliveryApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'food-delivery-app-demo',
    storageBucket: 'food-delivery-app-demo.appspot.com',
    iosBundleId: 'com.example.foodDeliveryApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'food-delivery-app-demo',
    storageBucket: 'food-delivery-app-demo.appspot.com',
  );

  /// True when options still contain placeholder secrets.
  static bool get isPlaceholder {
    // Check platform-agnostic placeholders without throwing on unsupported hosts.
    return android.apiKey == 'REPLACE_ME' ||
        android.appId == 'REPLACE_ME' ||
        ios.apiKey == 'REPLACE_ME' ||
        ios.appId == 'REPLACE_ME';
  }
}
