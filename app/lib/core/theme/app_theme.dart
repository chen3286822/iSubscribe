import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const String windowsFontFamily = 'Inter';
  static const List<String> windowsFontFallback = [
    'Microsoft YaHei UI',
    'Microsoft YaHei',
  ];

  static const Color appleBlue = Color(0xFF007AFF);
  static const Color appleBlueDark = Color(0xFF0A84FF);
  static const Color appleGreen = Color(0xFF34C759);
  static const Color appleOrange = Color(0xFFFF9500);
  static const Color appleRed = Color(0xFFFF3B30);

  static const Color lightBackground = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSecondaryText = Color(0xFF6E6E73);
  static const Color lightBorder = Color(0xFFE5E5EA);

  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkElevated = Color(0xFF2C2C2E);
  static const Color darkSecondaryText = Color(0xFF98989D);
  static const Color darkBorder = Color(0xFF38383A);

  /// Material glyphs referenced explicitly so `flutter build --release` icon tree-shaking
  /// keeps framework-internal icons (back arrow, dropdown chevron, checkmarks, etc.).
  static const List<IconData> retainedMaterialIcons = [
    Icons.check,
    Icons.close,
    Icons.cancel,
    Icons.arrow_back,
    Icons.arrow_back_ios,
    Icons.arrow_drop_down,
    Icons.arrow_drop_up,
    Icons.chevron_left,
    Icons.chevron_right,
    Icons.keyboard_arrow_down,
    Icons.more_vert,
    Icons.delete,
    Icons.edit,
    Icons.add,
    Icons.search,
    Icons.fingerprint,
    Icons.psychology_outlined,
    Icons.code_rounded,
    Icons.palette_outlined,
    Icons.dns_outlined,
    Icons.fitness_center,
  ];

  static ActionIconThemeData _actionIcons() {
    return ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(CupertinoIcons.back),
      closeButtonIconBuilder: (_) => const Icon(CupertinoIcons.xmark),
    );
  }

  static TextStyle? _withTabular(TextStyle? style) {
    if (style == null) return null;
    final existing = style.fontFeatures ?? const <FontFeature>[];
    if (existing.contains(const FontFeature.tabularFigures())) {
      return style;
    }
    return style.copyWith(
      fontFeatures: [...existing, const FontFeature.tabularFigures()],
    );
  }

  static TextTheme _withTabularFigures(TextTheme theme) {
    return theme.copyWith(
      displayLarge: _withTabular(theme.displayLarge),
      displayMedium: _withTabular(theme.displayMedium),
      displaySmall: _withTabular(theme.displaySmall),
      headlineLarge: _withTabular(theme.headlineLarge),
      headlineMedium: _withTabular(theme.headlineMedium),
      headlineSmall: _withTabular(theme.headlineSmall),
      titleLarge: _withTabular(theme.titleLarge),
      titleMedium: _withTabular(theme.titleMedium),
      titleSmall: _withTabular(theme.titleSmall),
      bodyLarge: _withTabular(theme.bodyLarge),
      bodyMedium: _withTabular(theme.bodyMedium),
      bodySmall: _withTabular(theme.bodySmall),
      labelLarge: _withTabular(theme.labelLarge),
      labelMedium: _withTabular(theme.labelMedium),
      labelSmall: _withTabular(theme.labelSmall),
    );
  }

  static ThemeData light({TargetPlatform? platform}) {
    assert(retainedMaterialIcons.isNotEmpty);
    final retainedCount = retainedMaterialIcons.length;
    final useWindowsFont = (platform ?? defaultTargetPlatform) == TargetPlatform.windows;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: useWindowsFont ? windowsFontFamily : null,
      fontFamilyFallback: useWindowsFont ? windowsFontFallback : null,
      colorScheme: ColorScheme.fromSeed(
        seedColor: appleBlue,
        brightness: Brightness.light,
        primary: appleBlue,
        surface: lightSurface,
      ),
      scaffoldBackgroundColor: lightBackground,
    );
    return base.copyWith(
      textTheme: _withTabularFigures(base.textTheme),
      primaryTextTheme: _withTabularFigures(base.primaryTextTheme),
      actionIconTheme: _actionIcons(),
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: retainedCount > 0 ? 0 : 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0x14000000), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBackground,
        foregroundColor: Color(0xFF1D1D1F),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF2F2F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(color: lightBorder, thickness: 0.7),
    );
  }

  static ThemeData dark({TargetPlatform? platform}) {
    final useWindowsFont = (platform ?? defaultTargetPlatform) == TargetPlatform.windows;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: useWindowsFont ? windowsFontFamily : null,
      fontFamilyFallback: useWindowsFont ? windowsFontFallback : null,
      colorScheme: ColorScheme.fromSeed(
        seedColor: appleBlueDark,
        brightness: Brightness.dark,
        primary: appleBlueDark,
        surface: darkSurface,
      ),
      scaffoldBackgroundColor: darkBackground,
    );
    return base.copyWith(
      textTheme: _withTabularFigures(base.textTheme),
      primaryTextTheme: _withTabularFigures(base.primaryTextTheme),
      actionIconTheme: _actionIcons(),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0x26FFFFFF), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(color: darkBorder, thickness: 0.7),
    );
  }

  static Color parseHexColor(String hex, {Color fallback = appleBlue}) {
    var clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      clean = 'FF$clean';
    }
    final parsed = int.tryParse(clean, radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }
}
