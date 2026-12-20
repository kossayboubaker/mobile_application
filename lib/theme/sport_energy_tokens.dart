import 'package:material_ui/material_ui.dart';
import 'sport_energy_colors.dart';

/// 4/8px spacing scale for consistent layout rhythm.
abstract final class SportEnergySpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Consistent corner radius tokens.
abstract final class SportEnergyRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// Elevation, ambient shadows, and controlled lime/emerald glows for 3D depth.
abstract final class SportEnergyShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x66000000),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x99000000),
      blurRadius: 28,
      spreadRadius: -4,
      offset: Offset(0, 14),
    ),
  ];

  static List<BoxShadow> limeGlow([double intensity = 0.22]) => [
        BoxShadow(
          color: SportEnergyColors.lime.withValues(alpha: intensity),
          blurRadius: 24,
          spreadRadius: -4,
          offset: const Offset(0, 6),
        ),
        const BoxShadow(
          color: Color(0x88000000),
          blurRadius: 20,
          offset: Offset(0, 10),
        ),
      ];

  static List<BoxShadow> emeraldGlow([double intensity = 0.25]) => [
        BoxShadow(
          color: SportEnergyColors.emerald.withValues(alpha: intensity),
          blurRadius: 24,
          spreadRadius: -4,
          offset: const Offset(0, 6),
        ),
      ];
}

/// Responsive layout breakpoints.
abstract final class SportEnergyBreakpoints {
  static const double compact = 360;
  static const double medium = 600;
  static const double expanded = 900;

  static int gridColumnsForWidth(double width) {
    if (width >= expanded) return 4;
    if (width >= medium) return 3;
    return 2;
  }
}
