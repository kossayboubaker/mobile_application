import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for the Sport Energy Obsidian Pulse 3D theme.
abstract final class SportEnergyColors {
  // Core OLED & layered anthracite surfaces
  static const Color background = Color(0xFF090B0A);
  static const Color backgroundSecondary = Color(0xFF101411);
  static const Color surface = Color(0xFF171C18);
  static const Color surfaceElevated = Color(0xFF202720);
  static const Color surfaceGlass = Color(0xB8171C18);

  // Brand accents: electric lime + deep athletic emerald
  static const Color lime = Color(0xFFB7FF35);
  static const Color limeMuted = Color(0xFF8FCF2A);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF064E3B);

  // Typography & borders
  static const Color textPrimary = Color(0xFFF7F9F6);
  static const Color textSecondary = Color(0xFFA6AEA7);
  static const Color outline = Color(0xFF2B342D);
  static const Color glassBorder = Color(0x1AFFFFFF);
  static const Color heroGlow = Color(0x33B7FF35);

  // Semantic colors
  static const Color error = Color(0xFFFF5A5F);
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFFB020);
  static const Color info = Color(0xFF38BDF8);
  static const Color violet = Color(0xFFA78BFA);

  /// Dark foreground color used on electric lime fills for WCAG AAA contrast.
  static const Color onLime = Color(0xFF090B0A);

  /// Harmonized Power BI chart series palette on dark surfaces.
  static const List<Color> chartSeries = [
    lime,
    emerald,
    info,
    warning,
    violet,
    error,
  ];

  // Signature gradients
  static const LinearGradient limeGradient = LinearGradient(
    colors: [lime, limeMuted],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [emerald, emeraldDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1F2B1D), Color(0xFF131A15), Color(0xFF0C120E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkSurfaceGradient = LinearGradient(
    colors: [surfaceElevated, surface],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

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
