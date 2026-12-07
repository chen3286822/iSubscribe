import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/theme/app_theme.dart';
import 'package:isubscribe/l10n/app_localizations.dart';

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

  testWidgets('Localized zh Windows theme preserves Inter + Microsoft YaHei UI and SwitchListTile styling', (tester) async {
    late ThemeData resolvedTheme;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.dark(platform: TargetPlatform.windows),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              resolvedTheme = Theme.of(context);
              return SwitchListTile(
                title: const Text('首期特价 / 续费调价'),
                value: false,
                onChanged: (_) {},
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(resolvedTheme.textTheme.bodyLarge?.fontFamily, 'Inter');
    expect(
      resolvedTheme.textTheme.bodyLarge?.fontFamilyFallback,
      ['Microsoft YaHei UI', 'Microsoft YaHei'],
    );
    expect(resolvedTheme.textTheme.bodyLarge?.letterSpacing, 0.0);
    expect(resolvedTheme.textTheme.bodyMedium?.fontFamily, 'Inter');
    expect(resolvedTheme.textTheme.bodyMedium?.letterSpacing, 0.0);
    expect(
      resolvedTheme.cupertinoOverrideTheme?.textTheme?.textStyle.fontFamily,
      'Inter',
    );
    expect(resolvedTheme.listTileTheme.titleTextStyle?.fontSize, 15);
    expect(resolvedTheme.listTileTheme.titleTextStyle?.fontFamily, 'Inter');
  });
}
