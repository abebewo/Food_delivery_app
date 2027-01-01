/// App-wide configuration flags.
///
/// `useFirebase` becomes `true` after a successful Firebase init in `main.dart`.
/// Until you connect a real Firebase project, the app uses **local demo auth**
/// so you can still register, log in, and test the UI.
class AppConfig {
  AppConfig._();

  /// Set at startup. Do not edit this by hand in screens.
  static bool useFirebase = false;

  static const String localUsersKey = 'local_users_v1';
  static const String localSessionUserIdKey = 'local_session_user_id';
  static const String localCartKey = 'local_cart_v1';
  static const String localOrdersKey = 'local_orders_v1';
  static const String localReviewsKey = 'local_reviews_v1';
  static const String localDeliveriesKey = 'local_deliveries_v1';
}
