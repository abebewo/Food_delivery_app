# FoodExpress — Food Delivery App

A modern food delivery mobile application built with **Flutter**, **Dart**, **Material Design 3**, **Provider**, and **Firebase** (with full offline demo mode fallback via `SharedPreferences`).

## Phase Progress

- [x] **Phase 1** — Project setup and UI theme
- [x] **Phase 2** — Authentication and user management
- [x] **Phase 3** — Home screen and restaurant listings
- [x] **Phase 4** — Food categories and food details
- [x] **Phase 5** — Shopping cart
- [x] **Phase 6** — Checkout and order placement
- [x] **Phase 7** — Order tracking
- [x] **Phase 8** — Reviews and ratings
- [x] **Phase 9** — Restaurant admin & delivery dashboards
- [x] **Phase 10** — Testing, debugging, and APK

## Supported User Roles

- **Customer** — browse restaurants & categories, search/filter/sort, view food details, manage persistent cart, place orders (Cash on Delivery or Simulated Online Payment), track 6-step delivery status, submit verified reviews, and manage profile/favorites.
- **Restaurant Administrator** — manage incoming orders (accept/reject/prepare/ready), add/edit/delete menu items and categories, toggle availability, update restaurant info, and view customer reviews.
- **Delivery Person** — accept ready deliveries, view customer delivery addresses, update current location notes, and mark orders delivered.

## Backend & Security

- Works immediately in **local demo mode** (`SharedPreferences`) with sample categories, restaurants, foods, and reviews.
- To connect Firebase Authentication and Cloud Firestore, follow [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md).
- Role- and ownership-based Firestore security rules are provided in [firestore.rules](firestore.rules).
- Automated & manual QA checklists are in [docs/TESTING.md](docs/TESTING.md).

## Common Commands

```bash
cd ~/FlutterProjects/food_delivery_app
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

## Project Structure

```text
lib/
  main.dart
  firebase_options.dart
  core/
    constants/   # colors, config, demo catalog, sizes, strings
    theme/       # Material 3 theme + Google Fonts (Poppins)
    utils/       # validators and navigation helpers
  models/        # User, Restaurant, Category, Food, CartItem, Order, Review, Delivery
  services/      # AuthService, DatabaseService (Firestore + local fallback)
  providers/     # Auth, Restaurant, Cart, Order, Review, Delivery providers
  screens/       # auth, home, restaurants, food, cart, checkout, orders, reviews, profile, admin, delivery
  widgets/       # reusable cards, buttons, inputs, cart badge, star ratings
firestore.rules  # role- and ownership-based Cloud Firestore security rules
docs/            # FIREBASE_SETUP.md, TESTING.md
test/            # widget_test.dart (unit + widget test suite)
```

## Tech Stack

- Flutter + Dart (`material_ui`, Material Design 3)
- Google Fonts (Poppins)
- Provider (state management)
- Firebase Auth & Cloud Firestore (with local demo fallback via `SharedPreferences`)
- `crypto` for demo-only local password hashing
