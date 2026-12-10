import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/motion.dart';

abstract final class AppColors {
  static const navy = Color(0xFF141423);
  static const teal = Color(0xFF7260EE);
  static const mint = Color(0xFF39C4A2);
  static const coral = Color(0xFFFF728F);
  static const gold = Color(0xFFF5AE54);
  static const violet = Color(0xFF8B62F0);
  static const blue = Color(0xFF5279F8);
}

/// Shared visual tokens. Surfaces and text resolve from the active color scheme.
abstract final class Design {
  static const radius = 26.0;
  static const fieldRadius = 18.0;
  static const pagePadding = 22.0;
  static const gap = 16.0;
  static const smallGap = 8.0;
  static List<BoxShadow> shadow(bool dark) => [
    BoxShadow(
      color: (dark ? Colors.black : const Color(0xFF9A95BC)).withValues(
        alpha: dark ? .15 : .065,
      ),
      blurRadius: 26,
      offset: const Offset(0, 8),
    ),
  ];
}

extension FinanceTheme on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get muted => colors.onSurfaceVariant;
  Color get accent => colors.primary;
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// Theme for joined scripts (Arabic, Urdu): no letter spacing, which would
  /// pull the connected letters apart.
  static ThemeData lightFor({required bool joinedScript}) =>
      _build(Brightness.light, joinedScript: joinedScript);
  static ThemeData darkFor({required bool joinedScript}) =>
      _build(Brightness.dark, joinedScript: joinedScript);

  /// Only set by the screenshot generator (tests have no system fonts). On a
  /// phone both stay null and the platform font is used.
  static String? fontFamily;
  static List<String>? fontFamilyFallback;

  static ThemeData _build(Brightness brightness, {bool joinedScript = false}) {
    TextStyle f(TextStyle style) => style.apply(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    final dark = brightness == Brightness.dark;
    double ls(double latin) => joinedScript ? 0 : latin;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: brightness,
      primary: dark ? const Color(0xFFB2A4FF) : AppColors.teal,
      onPrimary: dark ? const Color(0xFF27204B) : Colors.white,
      surface: dark ? const Color(0xFF202031) : Colors.white,
      onSurface: dark ? const Color(0xFFF0EFF8) : const Color(0xFF292A40),
      onSurfaceVariant: dark
          ? const Color(0xFFA6A4BB)
          : const Color(0xFF62627A),
      outlineVariant: dark ? const Color(0xFF36364C) : const Color(0xFFEEEDF5),
      error: dark ? AppColors.coral : const Color(0xFFC54967),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CopilotPageTransitions(),
          TargetPlatform.iOS: CopilotPageTransitions(),
          TargetPlatform.windows: CopilotPageTransitions(),
          TargetPlatform.macOS: CopilotPageTransitions(),
          TargetPlatform.linux: CopilotPageTransitions(),
        },
      ),
      scaffoldBackgroundColor: dark ? AppColors.navy : const Color(0xFFF8F8FC),
      textTheme: base.textTheme
          .copyWith(
            headlineLarge: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: ls(-1.3),
              color: scheme.onSurface,
              height: 1.18,
            ),
            headlineMedium: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              letterSpacing: ls(-1),
              color: scheme.onSurface,
              height: 1.2,
            ),
            titleLarge: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              letterSpacing: ls(-.4),
              color: scheme.onSurface,
            ),
            titleMedium: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
            bodyLarge: TextStyle(
              fontSize: 15,
              color: scheme.onSurface,
              height: 1.5,
            ),
            bodyMedium: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
            bodySmall: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          )
          .apply(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
          ),
      appBarTheme: AppBarTheme(
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: f(
          TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF272739) : const Color(0xFFFAFAFD),
        errorMaxLines: 2,
        labelStyle: f(TextStyle(color: scheme.onSurfaceVariant, fontSize: 14)),
        hintStyle: f(
          TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: .65)),
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 19,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Design.fieldRadius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Design.fieldRadius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Design.fieldRadius),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: f(
            TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: ls(.1),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        side: BorderSide.none,
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary.withValues(alpha: .15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .6),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark
            ? const Color(0xFF37314F)
            : const Color(0xFF37334F),
        contentTextStyle: f(const TextStyle(color: Colors.white)),
        actionTextColor: AppColors.mint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
