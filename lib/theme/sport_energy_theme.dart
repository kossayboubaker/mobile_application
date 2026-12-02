import 'package:material_ui/material_ui.dart';
import 'sport_energy_colors.dart';
import 'sport_energy_text_styles.dart';

/// Shared Material 3 dark theme matching the Sport Energy visual brief.
abstract final class SportEnergyTheme {
  static ThemeData darkTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: SportEnergyColors.lime,
      onPrimary: SportEnergyColors.onLime,
      primaryContainer: SportEnergyColors.surfaceElevated,
      onPrimaryContainer: SportEnergyColors.lime,
      secondary: SportEnergyColors.limeMuted,
      onSecondary: SportEnergyColors.onLime,
      secondaryContainer: SportEnergyColors.surfaceElevated,
      onSecondaryContainer: SportEnergyColors.textPrimary,
      tertiary: SportEnergyColors.info,
      onTertiary: SportEnergyColors.onLime,
      error: SportEnergyColors.error,
      onError: SportEnergyColors.textPrimary,
      surface: SportEnergyColors.surface,
      onSurface: SportEnergyColors.textPrimary,
      onSurfaceVariant: SportEnergyColors.textSecondary,
      outline: SportEnergyColors.outline,
      outlineVariant: SportEnergyColors.outline,
      shadow: Colors.black,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SportEnergyColors.background,
      canvasColor: SportEnergyColors.backgroundSecondary,
      appBarTheme: const AppBarTheme(
        backgroundColor: SportEnergyColors.backgroundSecondary,
        foregroundColor: SportEnergyColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: SportEnergyTextStyles.headline,
        iconTheme: IconThemeData(color: SportEnergyColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: SportEnergyColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SportEnergyColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
        titleTextStyle: SportEnergyTextStyles.sectionTitle,
        contentTextStyle: SportEnergyTextStyles.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SportEnergyColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: SportEnergyColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
        textStyle: SportEnergyTextStyles.body,
      ),
      dividerTheme: const DividerThemeData(
        color: SportEnergyColors.outline,
        thickness: 1,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: SportEnergyColors.lime,
        textColor: SportEnergyColors.textPrimary,
        subtitleTextStyle: SportEnergyTextStyles.bodyMuted,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SportEnergyColors.surface,
        labelStyle: SportEnergyTextStyles.bodyMuted,
        hintStyle: SportEnergyTextStyles.bodyMuted,
        prefixIconColor: SportEnergyColors.lime,
        suffixIconColor: SportEnergyColors.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SportEnergyColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SportEnergyColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SportEnergyColors.lime, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SportEnergyColors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SportEnergyColors.lime,
          foregroundColor: SportEnergyColors.onLime,
          disabledBackgroundColor: SportEnergyColors.surfaceElevated,
          disabledForegroundColor: SportEnergyColors.textSecondary,
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SportEnergyColors.textPrimary,
          side: const BorderSide(color: SportEnergyColors.outline),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SportEnergyColors.lime,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        elevation: 2,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SportEnergyColors.surfaceElevated,
        contentTextStyle: SportEnergyTextStyles.body,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: SportEnergyColors.backgroundSecondary,
        selectedItemColor: SportEnergyColors.lime,
        unselectedItemColor: SportEnergyColors.textSecondary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SportEnergyColors.lime,
        linearTrackColor: SportEnergyColors.surfaceElevated,
      ),
    );
  }
}
