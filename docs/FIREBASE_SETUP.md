# Firebase setup (Phase 2)

FoodExpress already includes Firebase Auth + Firestore code. Until you connect a
real Firebase project, the app runs in **local demo auth mode** so you can
register, log in, reset password (simulated), edit profile, and log out.

## 1. Create a Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/).
2. Create a project (for example `food-express`).
3. Enable **Authentication → Sign-in method → Email/Password**.
4. Create a **Cloud Firestore** database (start in test mode while learning, then tighten rules).

## 2. Register your Flutter apps

In Firebase Console:

- Add an **Android** app with package name `com.example.food_delivery_app`
- Add an **iOS** app with bundle id `com.example.foodDeliveryApp` (or your real id)

## 3. Configure FlutterFire

From the project root:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This replaces `lib/firebase_options.dart` with real (non-secret-in-git-safe) config
values for your project and can add `google-services.json` / `GoogleService-Info.plist`.

## 4. Firestore starter rules (learning only)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

We will expand rules for restaurants, orders, and deliveries in later phases.

## 5. Confirm cloud mode

Restart the app. The yellow/local demo banner should disappear once Firebase
initializes successfully (`AppConfig.useFirebase == true`).

## Security notes

- Never hardcode production API secrets into chat or screenshots.
- Do not commit service-account private keys.
- Local demo mode hashes passwords only for practice — Firebase Auth is the
  real production password store.
