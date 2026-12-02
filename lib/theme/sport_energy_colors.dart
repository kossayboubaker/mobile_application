import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for the Sport Energy Premium Athletic Dark theme.
abstract final class SportEnergyColors {
  static const Color background = Color(0xFF090B0A);
  static const Color backgroundSecondary = Color(0xFF101411);
  static const Color surface = Color(0xFF171C18);
  static const Color surfaceElevated = Color(0xFF202720);

  static const Color lime = Color(0xFFB7FF35);
  static const Color limeMuted = Color(0xFF8FCF2A);

  static const Color textPrimary = Color(0xFFF7F9F6);
  static const Color textSecondary = Color(0xFFA6AEA7);
  static const Color outline = Color(0xFF2B342D);

  static const Color error = Color(0xFFFF5A5F);
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFFB020);
  static const Color info = Color(0xFF38BDF8);

  /// Dark foreground color used on electric lime fills for accessible contrast.
  static const Color onLime = Color(0xFF090B0A);

  /// Difficulty semantic color helper preserving consistent contrast on dark surfaces.
  static Color difficultyColor(String difficulty) {
    final lower = difficulty.toLowerCase();
    if (lower.contains('débutant') ||
        lower.contains('beginner') ||
        lower.contains('facile')) {
      return success;
    }
    if (lower.contains('intermédiaire') ||
        lower.contains('intermediate') ||
        lower.contains('moyen')) {
      return warning;
    }
    if (lower.contains('avancé') ||
        lower.contains('advanced') ||
        lower.contains('difficile')) {
      return error;
    }
    return textSecondary;
  }
}
