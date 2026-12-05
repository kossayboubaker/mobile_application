import 'package:material_ui/material_ui.dart';
import 'sport_energy_colors.dart';
import 'sport_energy_text_styles.dart';
import 'sport_energy_tokens.dart';

/// Shared Material 3 dark theme matching the Sport Energy Obsidian Pulse 3D direction.
abstract final class SportEnergyTheme {
  static ThemeData darkTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: SportEnergyColors.lime,
      onPrimary: SportEnergyColors.onLime,
      primaryContainer: SportEnergyColors.surfaceElevated,
      onPrimaryContainer: SportEnergyColors.lime,
      secondary: SportEnergyColors.emerald,
      onSecondary: SportEnergyColors.onLime,
      secondaryContainer: SportEnergyColors.emeraldDark,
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

    const textTheme = TextTheme(
      displayLarge: SportEnergyTextStyles.displayLarge,
      headlineMedium: SportEnergyTextStyles.headline,
      titleLarge: SportEnergyTextStyles.sectionTitle,
      titleMedium: SportEnergyTextStyles.cardTitle,
      bodyLarge: SportEnergyTextStyles.body,
      bodyMedium: SportEnergyTextStyles.body,
      bodySmall: SportEnergyTextStyles.bodyMuted,
      labelLarge: SportEnergyTextStyles.label,
      labelSmall: SportEnergyTextStyles.caption,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: SportEnergyTextStyles.bodyFont,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: SportEnergyColors.background,
      canvasColor: SportEnergyColors.backgroundSecondary,
      appBarTheme: const AppBarTheme(
        backgroundColor: SportEnergyColors.backgroundSecondary,
        foregroundColor: SportEnergyColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: SportEnergyTextStyles.headline,
        iconTheme: IconThemeData(color: SportEnergyColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: SportEnergyColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: SportEnergyRadius.lgAll,
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SportEnergyColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: SportEnergyRadius.xlAll,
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
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: SportEnergyRadius.mdAll,
          side: const BorderSide(color: SportEnergyColors.outline),
        ),
        textStyle: SportEnergyTextStyles.body,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: SportEnergyTextStyles.body,
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(
            SportEnergyColors.surfaceElevated,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: SportEnergyRadius.mdAll,
              side: const BorderSide(color: SportEnergyColors.outline),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SportEnergyColors.surface,
        selectedColor: SportEnergyColors.lime,
        disabledColor: SportEnergyColors.surfaceElevated,
        labelStyle: SportEnergyTextStyles.label.copyWith(
          color: SportEnergyColors.textPrimary,
        ),
        secondaryLabelStyle: SportEnergyTextStyles.label.copyWith(
          color: SportEnergyColors.onLime,
        ),
        side: const BorderSide(color: SportEnergyColors.outline),
        shape: RoundedRectangleBorder(borderRadius: SportEnergyRadius.pillAll),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: SportEnergyColors.lime,
        unselectedLabelColor: SportEnergyColors.textSecondary,
        indicatorColor: SportEnergyColors.lime,
        dividerColor: SportEnergyColors.outline,
        labelStyle: SportEnergyTextStyles.label,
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
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SportEnergyColors.onLime;
          }
          return SportEnergyColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SportEnergyColors.lime;
          }
          return SportEnergyColors.surfaceElevated;
        }),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: SportEnergyColors.lime,
        inactiveTrackColor: SportEnergyColors.surfaceElevated,
        thumbColor: SportEnergyColors.lime,
        overlayColor: SportEnergyColors.heroGlow,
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
          borderRadius: SportEnergyRadius.mdAll,
          borderSide: const BorderSide(color: SportEnergyColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SportEnergyRadius.mdAll,
          borderSide: const BorderSide(color: SportEnergyColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SportEnergyRadius.mdAll,
          borderSide: const BorderSide(color: SportEnergyColors.lime, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SportEnergyRadius.mdAll,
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
            fontFamily: SportEnergyTextStyles.displayFont,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: SportEnergyRadius.mdAll),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SportEnergyColors.textPrimary,
          side: const BorderSide(color: SportEnergyColors.outline),
          textStyle: const TextStyle(
            fontFamily: SportEnergyTextStyles.bodyFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: SportEnergyRadius.mdAll),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SportEnergyColors.lime,
          textStyle: const TextStyle(
            fontFamily: SportEnergyTextStyles.bodyFont,
            fontWeight: FontWeight.w600,
          ),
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
          borderRadius: SportEnergyRadius.mdAll,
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
