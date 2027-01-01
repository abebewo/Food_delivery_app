import 'package:material_ui/material_ui.dart';

/// Central color palette for the Food Delivery app.
///
/// Keeping colors in one place makes it easy to stay consistent and
/// change the look of the whole app later from a single file.
class AppColors {
  AppColors._();

  // Brand colors (from the project design brief)
  static const Color primary = Color(0xFFFF6B00); // Orange
  static const Color secondary = Color(0xFF4E342E); // Dark brown
  static const Color accent = Color(0xFF2E7D32); // Green

  // Surfaces
  static const Color background = Color(0xFFFFF8F3); // Light cream
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF5EDE6);

  // Text
  static const Color textPrimary = Color(0xFF2D2D2D); // Dark gray
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Feedback
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFD32F2F);
  static const Color warning = Color(0xFFF9A825);
  static const Color border = Color(0xFFE0D5CC);
}
