import 'package:flutter/material.dart';

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0;
  static const section = 20.0;
  static const listBottom = 96.0;
  static const page = EdgeInsets.all(lg);
  static const list = EdgeInsets.fromLTRB(lg, sm, lg, listBottom);
  static const tile = EdgeInsets.symmetric(horizontal: lg, vertical: 6);
}

class AppTheme {
  static ThemeData get light {
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B7A2C),
          brightness: Brightness.light,
        ).copyWith(
          primary: const Color(0xFF1B7A2C),
          primaryContainer: const Color(0xffdef2df),
          onPrimaryContainer: const Color(0xff14532d),
          tertiary: const Color(0xffa64c07),
          onPrimary: Colors.white,
          secondary: const Color(0xFF14532D),
          onSecondary: Colors.white,
          secondaryContainer: const Color(0xFFF3F3EE),
          onSecondaryContainer: const Color(0xFF14532D),
          surface: Colors.white,
          onSurface: const Color(0xFF1C1C1C),
          onSurfaceVariant: const Color(0xFF616161),
          surfaceContainerLow: const Color(0xFFF3F3EE),
          outline: const Color(0xFFDADDD7),
          outlineVariant: const Color(0xFFE8EAE5),
          error: const Color(0xFFB3261E),
          onError: Colors.white,
        );
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final textTheme = base.textTheme
        .apply(bodyColor: colors.onSurface, displayColor: colors.secondary)
        .copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            color: colors.secondary,
            fontWeight: FontWeight.bold,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            color: colors.secondary,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        );
    final buttonStyle = FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: colors.outline),
    );

    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xfff6f8f5),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected)
                ? colors.secondary
                : colors.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.bold
                : FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),

      textTheme: textTheme,
      listTileTheme: ListTileThemeData(
        iconColor: colors.primary,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.xs,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.primaryContainer,
      ),
      chipTheme: ChipThemeData(
        selectedColor: colors.primaryContainer,
        showCheckmark: false,
        side: BorderSide(color: colors.outlineVariant),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.inverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.md),
        ),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.secondary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
        ).merge(buttonStyle),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
        ).merge(buttonStyle),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          side: BorderSide(color: colors.outlineVariant),
        ).merge(buttonStyle),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.secondary,
        ).merge(buttonStyle),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.lg),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }
}
