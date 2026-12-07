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

  static TextStyle? _polishStyle(
    TextStyle? style, {
    required bool useWindowsFont,
    bool clearLetterSpacing = false,
  }) {
    if (style == null) return null;
    final existing = style.fontFeatures ?? const <FontFeature>[];
    final nextFeatures = existing.contains(const FontFeature.tabularFigures())
        ? existing
        : [...existing, const FontFeature.tabularFigures()];
    return style.copyWith(
      fontFamily: useWindowsFont ? windowsFontFamily : null,
      fontFamilyFallback: useWindowsFont ? windowsFontFallback : null,
      letterSpacing: (useWindowsFont && clearLetterSpacing) ? 0.0 : null,
      fontFeatures: nextFeatures,
    );
  }

  static TextTheme _polishTextTheme(
    TextTheme theme, {
    required bool useWindowsFont,
  }) {
    return theme.copyWith(
      displayLarge: _polishStyle(theme.displayLarge, useWindowsFont: useWindowsFont),
      displayMedium: _polishStyle(theme.displayMedium, useWindowsFont: useWindowsFont),
      displaySmall: _polishStyle(theme.displaySmall, useWindowsFont: useWindowsFont),
      headlineLarge: _polishStyle(theme.headlineLarge, useWindowsFont: useWindowsFont),
      headlineMedium: _polishStyle(theme.headlineMedium, useWindowsFont: useWindowsFont),
      headlineSmall: _polishStyle(theme.headlineSmall, useWindowsFont: useWindowsFont),
      titleLarge: _polishStyle(theme.titleLarge, useWindowsFont: useWindowsFont),
      titleMedium: _polishStyle(
        theme.titleMedium,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      titleSmall: _polishStyle(
        theme.titleSmall,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      bodyLarge: _polishStyle(
        theme.bodyLarge,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      bodyMedium: _polishStyle(
        theme.bodyMedium,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      bodySmall: _polishStyle(
        theme.bodySmall,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      labelLarge: _polishStyle(
        theme.labelLarge,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      labelMedium: _polishStyle(
        theme.labelMedium,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
      labelSmall: _polishStyle(
        theme.labelSmall,
        useWindowsFont: useWindowsFont,
        clearLetterSpacing: true,
      ),
    );
  }

  static CupertinoThemeData? _cupertinoTheme({
    required Brightness brightness,
    required Color primaryColor,
    required Color onSurfaceColor,
    required bool useWindowsFont,
  }) {
    if (!useWindowsFont) return null;
    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: primaryColor,
      textTheme: CupertinoTextThemeData(
        textStyle: TextStyle(
          fontFamily: windowsFontFamily,
          fontFamilyFallback: windowsFontFallback,
          color: onSurfaceColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  static ListTileThemeData _listTileTheme({
    required Color titleColor,
    required Color subtitleColor,
    required bool useWindowsFont,
  }) {
    return ListTileThemeData(
      titleTextStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: useWindowsFont ? 0.0 : null,
        color: titleColor,
        fontFamily: useWindowsFont ? windowsFontFamily : null,
        fontFamilyFallback: useWindowsFont ? windowsFontFallback : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        letterSpacing: useWindowsFont ? 0.0 : null,
        color: subtitleColor,
        fontFamily: useWindowsFont ? windowsFontFamily : null,
        fontFamilyFallback: useWindowsFont ? windowsFontFallback : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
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
      textTheme: _polishTextTheme(base.textTheme, useWindowsFont: useWindowsFont),
      primaryTextTheme: _polishTextTheme(
        base.primaryTextTheme,
        useWindowsFont: useWindowsFont,
      ),
      cupertinoOverrideTheme: _cupertinoTheme(
        brightness: Brightness.light,
        primaryColor: appleBlue,
        onSurfaceColor: const Color(0xFF1D1D1F),
        useWindowsFont: useWindowsFont,
      ),
      listTileTheme: _listTileTheme(
        titleColor: base.colorScheme.onSurface,
        subtitleColor: lightSecondaryText,
        useWindowsFont: useWindowsFont,
      ),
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
      textTheme: _polishTextTheme(base.textTheme, useWindowsFont: useWindowsFont),
      primaryTextTheme: _polishTextTheme(
        base.primaryTextTheme,
        useWindowsFont: useWindowsFont,
      ),
      cupertinoOverrideTheme: _cupertinoTheme(
        brightness: Brightness.dark,
        primaryColor: appleBlueDark,
        onSurfaceColor: Colors.white,
        useWindowsFont: useWindowsFont,
      ),
      listTileTheme: _listTileTheme(
        titleColor: base.colorScheme.onSurface,
        subtitleColor: darkSecondaryText,
        useWindowsFont: useWindowsFont,
      ),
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
