/// Spacing, radii, and common sizes used across screens.
///
/// Prefer these values instead of magic numbers like `16` or `12`
/// scattered through the UI code.
class AppSizes {
  AppSizes._();

  // Spacing scale
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  // Corner radius
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 999;

  // Component sizes
  static const double buttonHeight = 52;
  static const double iconSm = 20;
  static const double iconMd = 24;
  static const double iconLg = 32;
  static const double logoSize = 88;
}
