import 'package:material_ui/material_ui.dart';
import 'sport_energy_colors.dart';

/// Centralized typography scale for Sport Energy (Obsidian Pulse 3D).
/// Uses Space Grotesk for geometric athletic headings/KPIs and Plus Jakarta Sans for UI/body.
abstract final class SportEnergyTextStyles {
  static const String displayFont = 'SpaceGrotesk';
  static const String bodyFont = 'PlusJakartaSans';

  static const TextStyle kpiHero = TextStyle(
    fontFamily: displayFont,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.05,
    fontFeatures: [FontFeature.tabularFigures()],
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle displayLarge = TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.15,
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: displayFont,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.2,
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: displayFont,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.25,
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: SportEnergyColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: SportEnergyColors.textSecondary,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: SportEnergyColors.lime,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: SportEnergyColors.textSecondary,
  );

  static const TextStyle metricLarge = TextStyle(
    fontFamily: displayFont,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.1,
    fontFeatures: [FontFeature.tabularFigures()],
    color: SportEnergyColors.textPrimary,
  );

  static const TextStyle metricMedium = TextStyle(
    fontFamily: displayFont,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
    color: SportEnergyColors.textPrimary,
  );
}
