# FoodExpress — Testing Documentation (Phase 10)

This guide covers automated tests, manual QA scenarios across all three user roles, and pre-release checks before deploying with Firebase.

## 1. Automated Test Suite

Run static analysis and all unit/widget tests from the project root:

```bash
cd ~/FlutterProjects/food_delivery_app
flutter analyze
flutter test
```

### Coverage Summary (`test/widget_test.dart` — 24 tests)

| Phase | Area Covered | Test Type |
| --- | --- | --- |
| Phase 2 | `WelcomeScreen` displays branding, Get Started, and Log In | Widget |
| Phase 3 | Loads 9 categories & restaurants; category/search filtering; rating sort | Unit |
| Phase 3 | `HomeShell` navigation between Home, Restaurants, and Favorites + Pizza filter | Widget |
| Phase 4 | Food catalog loading & filtering by category and restaurant | Unit |
| Phase 4 | `CategoryFoodsScreen` available-only filter chip | Widget |
| Phase 4 | `FoodDetailScreen` quantity updates, live total, Add to Cart, unavailable disable | Widget |
| Phase 4 | `RestaurantDetailScreen` renders live menu items | Widget |
| Phase 5 | Cart subtotal/deliveryFee/total math, cross-restaurant conflict & replace, `SharedPreferences` persistence | Unit |
| Phase 5 | `CartScreen` empty-state protection and live rebuild on quantity increment | Widget |
| Phase 6 | Unique `ORD-` ID generation, Cash on Delivery vs Simulated Online Payment status, persistence | Unit |
| Phase 6 | `CheckoutScreen` validation, payment selection, cart clearing, confirmation screen | Widget |
| Phase 7 | Active vs Previous order partitioning across all 6 tracking statuses | Unit |
| Phase 7 | `OrderHistoryScreen` tabs and `OrderTrackingScreen` 6-step timeline + demo advance | Widget |
| Phase 8 | Delivered-order review eligibility, duplicate blocking, restaurant/food average rating | Unit |
| Phase 8 | `ReviewScreen` star selection, submission, and post-submission form lock | Widget |
| Phase 9 | Unauthorized access blocked (`Access Denied`) on Admin & Delivery dashboards | Widget |
| Phase 9 | Admin food add/toggle/delete and delivery assignment → `Delivered` flow | Unit |

## 2. Manual End-to-End QA Checklist

Run the app on an emulator or physical Android device (`flutter run`):

### A. Customer Flow
- [ ] Register a new customer account (verify validation on empty fields, bad email, short password, mismatched confirm password).
- [ ] Log out and log back in; verify profile details persist after restarting the app.
- [ ] On **Home**: change delivery location, search restaurants, tap a category card, tap a recommended dish, and toggle a favorite heart.
- [ ] On **Restaurants**: filter by category chip, search by name, sort by **Top Rated**, **Fastest**, and **Lowest Fee**.
- [ ] On **Favorites**: confirm saved restaurants appear and removing one updates immediately.
- [ ] On **Food Details**: change quantity, verify subtotal updates, tap **Add to Cart**, confirm badge count updates.
- [ ] Try adding a dish from a *different* restaurant; confirm `"Start a new cart?"` dialog appears.
- [ ] On **Cart**: increment/decrement quantities, remove an item and test **Undo**, verify subtotal + delivery fee = total, test **Clear Cart** dialog.
- [ ] On **Checkout**: verify empty-field errors, place one **Cash on Delivery** order (`Pending`) and one **Simulated Online Payment** order (`Paid`), verify cart clears and unique Order ID is displayed.
- [ ] On **Order Tracking**: confirm 6-step timeline renders; in demo mode use **Advance Status (Demo)** to step through to **Delivered**; verify order moves from **Active** to **Previous**.
- [ ] On **Reviews**: verify non-delivered orders cannot be reviewed, submit a 1–5 star review on a delivered order, verify average rating updates and duplicate submission is blocked.

### B. Restaurant Administrator Flow (Demo Role Switcher → Restaurant Admin)
- [ ] Open **Orders** tab: accept an incoming order, advance to **Preparing Food**, and mark **Ready for Pickup** (also verify rejecting a separate order sets `Rejected`).
- [ ] Open **Menu** tab: add a food item, edit price/description, toggle availability off/on, delete with confirmation, and add a new category.
- [ ] Open **Restaurant** tab: update delivery fee, ETA, description, and Open/Closed status, then save.
- [ ] Open **Reviews** tab: verify average rating and customer comments match submitted reviews.

### C. Delivery Person Flow (Demo Role Switcher → Delivery Person)
- [ ] Open **Available** tab: accept an order marked **Ready for Pickup**.
- [ ] Open **My Deliveries** tab: inspect customer name, phone, and address; update current location note.
- [ ] Tap **Start Delivery** (`Out for Delivery`), then **Mark Delivered** (`Delivered`).
- [ ] Switch back to Customer role and confirm the order shows **Delivered** with **Rate & Review Order** unlocked.

## 3. Firebase Production Readiness Checklist

Before shipping with live backend services:
- [ ] Complete [FIREBASE_SETUP.md](FIREBASE_SETUP.md) and replace placeholder values in `lib/firebase_options.dart`.
- [ ] Deploy [firestore.rules](../firestore.rules) to Cloud Firestore.
- [ ] Verify clients cannot self-promote `users/{uid}.role` in Firestore rules simulator.
- [ ] Configure Google Maps API key via Android manifest / environment config (never hardcode keys in Dart source).
- [ ] Configure Firebase Storage rules and FCM notification credentials when enabling image uploads and push notifications.

## 4. Android Release APK Build

```bash
flutter build apk --release
```

Output artifact: `build/app/outputs/flutter-apk/app-release.apk`
