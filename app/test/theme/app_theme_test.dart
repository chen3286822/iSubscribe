import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/theme/app_theme.dart';

void main() {
  test('Windows theme uses Inter font with Microsoft YaHei fallback and tabular figures', () {
    for (final theme in [
      AppTheme.light(platform: TargetPlatform.windows),
      AppTheme.dark(platform: TargetPlatform.windows),
    ]) {
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(
        theme.textTheme.bodyMedium?.fontFamilyFallback,
        ['Microsoft YaHei UI', 'Microsoft YaHei'],
      );
      expect(
        theme.textTheme.bodyMedium?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(theme.textTheme.titleLarge?.fontFamily, 'Inter');
      expect(
        theme.primaryTextTheme.bodyMedium?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    }
  });

  test('Apple platforms preserve native font and enable tabular figures', () {
    for (final theme in [
      AppTheme.light(platform: TargetPlatform.macOS),
      AppTheme.dark(platform: TargetPlatform.iOS),
    ]) {
      expect(theme.textTheme.bodyMedium?.fontFamily, isNot('Inter'));
      expect(
        theme.textTheme.bodyMedium?.fontFamilyFallback ?? const <String>[],
        isNot(contains('Microsoft YaHei UI')),
      );
      expect(
        theme.textTheme.bodyMedium?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    }
  });
}
