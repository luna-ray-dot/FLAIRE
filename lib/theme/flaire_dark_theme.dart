import 'package:flutter/material.dart';
import 'package:flaire/theme/flaire_design_system.dart';

/// Comprehensive Dark Theme for FLAIRE
///
/// Full dark mode implementation with proper color schemes,
/// component themes, and WCAG AA contrast compliance.

class FlaireDarkTheme {
  FlaireDarkTheme._();

  /// Complete dark theme data
  static ThemeData get theme => ThemeData(
        brightness: Brightness.dark,

        // Color Scheme
        colorScheme: const ColorScheme.dark(
          primary: FlaireColors.primaryLight,
          primaryContainer: FlaireColors.primaryDark,
          secondary: FlaireColors.secondaryLight,
          secondaryContainer: FlaireColors.secondaryDark,
          tertiary: FlaireColors.accentLight,
          tertiaryContainer: FlaireColors.accentDark,
          error: FlaireColors.errorLight,
          errorContainer: FlaireColors.errorDark,
          surface: FlaireColors.surfaceDark,
          background: FlaireColors.backgroundDark,
          onPrimary: FlaireColors.neutralDark900,
          onSecondary: FlaireColors.neutralDark900,
          onSurface: FlaireColors.textPrimaryDark,
          onBackground: FlaireColors.textPrimaryDark,
          onError: FlaireColors.neutralDark900,
          outline: FlaireColors.borderDark,
        ),

        // Scaffold
        scaffoldBackgroundColor: FlaireColors.backgroundDark,

        // Card
        cardColor: FlaireColors.cardDark,
        cardTheme: CardThemeData(
          color: FlaireColors.cardDark,
          elevation: FlaireElevation.sm,
          shape: RoundedRectangleBorder(
            borderRadius: FlaireBorderRadius.xlRadius,
          ),
        ),

        // App Bar
        appBarTheme: const AppBarTheme(
          backgroundColor: FlaireColors.surfaceDark,
          foregroundColor: FlaireColors.textPrimaryDark,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(
            color: FlaireColors.textPrimaryDark,
          ),
          titleTextStyle: FlaireTypography.h5,
        ),

        // Bottom Navigation
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: FlaireColors.surfaceDark,
          selectedItemColor: FlaireColors.primary,
          unselectedItemColor: FlaireColors.textSecondaryDark,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),

        // Text Theme
        textTheme: const TextTheme(
          displayLarge: FlaireTypography.display1,
          displayMedium: FlaireTypography.display2,
          displaySmall: FlaireTypography.display3,
          headlineLarge: FlaireTypography.h1,
          headlineMedium: FlaireTypography.h2,
          headlineSmall: FlaireTypography.h3,
          titleLarge: FlaireTypography.h4,
          titleMedium: FlaireTypography.h5,
          titleSmall: FlaireTypography.h6,
          bodyLarge: FlaireTypography.bodyLarge,
          bodyMedium: FlaireTypography.bodyMedium,
          bodySmall: FlaireTypography.bodySmall,
          labelLarge: FlaireTypography.labelLarge,
          labelMedium: FlaireTypography.labelMedium,
          labelSmall: FlaireTypography.labelSmall,
        ).apply(
          bodyColor: FlaireColors.textPrimaryDark,
          displayColor: FlaireColors.textPrimaryDark,
        ),

        // Input Decoration
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: FlaireColors.neutralDark100,
          contentPadding: const EdgeInsets.all(FlaireSpacing.md),
          border: OutlineInputBorder(
            borderRadius: FlaireBorderRadius.lgRadius,
            borderSide: const BorderSide(color: FlaireColors.borderDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: FlaireBorderRadius.lgRadius,
            borderSide: const BorderSide(color: FlaireColors.borderDark),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: FlaireBorderRadius.lgRadius,
            borderSide: const BorderSide(color: FlaireColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: FlaireBorderRadius.lgRadius,
            borderSide: const BorderSide(color: FlaireColors.error),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: FlaireBorderRadius.lgRadius,
            borderSide: const BorderSide(color: FlaireColors.error, width: 2),
          ),
          hintStyle: FlaireTypography.bodyMedium.copyWith(
            color: FlaireColors.textTertiaryDark,
          ),
          labelStyle: FlaireTypography.labelLarge.copyWith(
            color: FlaireColors.textSecondaryDark,
          ),
          errorStyle: FlaireTypography.bodySmall.copyWith(
            color: FlaireColors.errorLight,
          ),
        ),

        // Elevated Button
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: FlaireColors.primary,
            foregroundColor: FlaireColors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: FlaireSpacing.lg,
              vertical: FlaireSpacing.md,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: FlaireBorderRadius.lgRadius,
            ),
            elevation: FlaireElevation.sm,
            textStyle: FlaireTypography.button,
          ),
        ),

        // Outlined Button
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: FlaireColors.primary,
            padding: const EdgeInsets.symmetric(
              horizontal: FlaireSpacing.lg,
              vertical: FlaireSpacing.md,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: FlaireBorderRadius.lgRadius,
            ),
            side: const BorderSide(color: FlaireColors.primary),
            textStyle: FlaireTypography.button,
          ),
        ),

        // Text Button
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: FlaireColors.primary,
            padding: const EdgeInsets.symmetric(
              horizontal: FlaireSpacing.md,
              vertical: FlaireSpacing.sm,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: FlaireBorderRadius.mdRadius,
            ),
            textStyle: FlaireTypography.button,
          ),
        ),

        // Icon Button
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: FlaireColors.textPrimaryDark,
            minimumSize: const Size(
              FlaireTouchTargets.minimum,
              FlaireTouchTargets.minimum,
            ),
          ),
        ),

        // FAB
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: FlaireColors.primary,
          foregroundColor: FlaireColors.white,
          elevation: FlaireElevation.lg,
        ),

        // Divider
        dividerColor: FlaireColors.dividerDark,
        dividerTheme: const DividerThemeData(
          color: FlaireColors.dividerDark,
          thickness: 1,
          space: FlaireSpacing.md,
        ),

        // Snackbar
        snackBarTheme: SnackBarThemeData(
          backgroundColor: FlaireColors.neutralDark200,
          contentTextStyle: FlaireTypography.bodyMedium.copyWith(
            color: FlaireColors.textPrimaryDark,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: FlaireBorderRadius.mdRadius,
          ),
        ),

        // Dialog
        dialogTheme: DialogThemeData(
          backgroundColor: FlaireColors.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: FlaireBorderRadius.xlRadius,
          ),
          titleTextStyle: FlaireTypography.h5.copyWith(
            color: FlaireColors.textPrimaryDark,
          ),
          contentTextStyle: FlaireTypography.bodyMedium.copyWith(
            color: FlaireColors.textSecondaryDark,
          ),
        ),

        // Bottom Sheet
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: FlaireColors.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(FlaireBorderRadius.xxl),
            ),
          ),
          elevation: FlaireElevation.xl,
        ),

        // Switch
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FlaireColors.white;
            }
            return FlaireColors.neutral400;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FlaireColors.primary;
            }
            return FlaireColors.neutralDark200;
          }),
        ),

        // Checkbox
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FlaireColors.primary;
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(FlaireColors.white),
          side: const BorderSide(color: FlaireColors.borderDark, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FlaireBorderRadius.xs),
          ),
        ),

        // Radio
        radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FlaireColors.primary;
            }
            return FlaireColors.textSecondaryDark;
          }),
        ),

        // Slider
        sliderTheme: const SliderThemeData(
          activeTrackColor: FlaireColors.primary,
          inactiveTrackColor: FlaireColors.neutralDark200,
          thumbColor: FlaireColors.primary,
          overlayColor: Color(0x29009688),
        ),

        // Progress Indicator
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: FlaireColors.primary,
          circularTrackColor: FlaireColors.neutralDark200,
          linearTrackColor: FlaireColors.neutralDark200,
        ),

        // Tooltip
        tooltipTheme: TooltipThemeData(
          decoration: BoxDecoration(
            color: FlaireColors.neutralDark800,
            borderRadius: FlaireBorderRadius.smRadius,
          ),
          textStyle: FlaireTypography.bodySmall.copyWith(
            color: FlaireColors.white,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: FlaireSpacing.sm,
            vertical: FlaireSpacing.xs,
          ),
        ),

        // List Tile
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(
            horizontal: FlaireSpacing.md,
            vertical: FlaireSpacing.xs,
          ),
          iconColor: FlaireColors.textSecondaryDark,
          textColor: FlaireColors.textPrimaryDark,
        ),

        // Chip
        chipTheme: ChipThemeData(
          backgroundColor: FlaireColors.neutralDark200,
          deleteIconColor: FlaireColors.textSecondaryDark,
          labelStyle: FlaireTypography.labelMedium.copyWith(
            color: FlaireColors.textPrimaryDark,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: FlaireSpacing.sm,
            vertical: FlaireSpacing.xs,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: FlaireBorderRadius.mdRadius,
          ),
        ),

        // TabBar
        tabBarTheme: TabBarThemeData(
          labelColor: FlaireColors.primary,
          unselectedLabelColor: FlaireColors.textSecondaryDark,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: UnderlineTabIndicator(
            borderSide: const BorderSide(
              color: FlaireColors.primary,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(FlaireSpacing.xs),
          ),
          labelStyle: FlaireTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: FlaireTypography.labelLarge,
        ),
      );
}
