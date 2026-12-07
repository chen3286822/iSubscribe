import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/app.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/theme/app_theme.dart';
import 'package:isubscribe/core/widgets/currency_flag_icon.dart';
import 'package:isubscribe/features/settings/preset_sources_screen.dart';
import 'package:isubscribe/features/settings/settings_screen.dart';
import 'package:isubscribe/features/subscriptions/ai_import_screen.dart';
import 'package:isubscribe/features/subscriptions/subscription_form_screen.dart';
import 'package:isubscribe/l10n/app_localizations.dart';
import 'package:isubscribe/sync/sync_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('App launches directly to Dashboard in pure offline mode without login gate', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const ISubscribeApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('总览'), findsAtLeastNWidgets(1));
    expect(find.text('本月预计支出'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Add Subscription shows built-in presets immediately on Frame 1', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SubscriptionFormScreen(),
        ),
      ),
    );

    await tester.pump();
    expect(find.text('从预设模板选择'), findsOneWidget);
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.textContaining('全部模板'), findsOneWidget);

    await tester.tap(find.text('ChatGPT'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, 'ChatGPT Plus'), findsOneWidget);
    expect(find.byKey(const Key('preset_tier_bar')), findsOneWidget);
    expect(find.textContaining('Pro · \$200/月'), findsOneWidget);

    await tester.tap(find.textContaining('Pro · \$200/月'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, 'ChatGPT Pro'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '200.0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Add Subscription supports inline category filtering and fuzzy name autocomplete', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SubscriptionFormScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap category chip to show all templates in that category inline
    await tester.ensureVisible(find.text('电商与生活会员'));
    await tester.tap(find.text('电商与生活会员'));
    await tester.pump();
    expect(find.text('京东 PLUS 会员'), findsOneWidget);

    // Type a fuzzy shorthand into 服务名称 field and select candidate
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, 'b站');
    await tester.pump();
    expect(find.text('匹配预设模板（点击一键填充）'), findsOneWidget);
    expect(find.text('哔哩哔哩'), findsAtLeastNWidgets(1));

    final suggestionText = find.text('哔哩哔哩').first;
    await tester.ensureVisible(suggestionText);
    await tester.tap(suggestionText);
    await tester.pump();
    expect(find.widgetWithText(TextFormField, '哔哩哔哩大会员'), findsOneWidget);
    expect(find.text('匹配预设模板（点击一键填充）'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Preset picker supports single-row featured categories with + expansion, dynamic tier bar, and alphabetical company grouping', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SubscriptionFormScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Default collapsed category row shows the 4 hottest categories + expand button, hiding 云存储与网盘
    expect(find.text('AI 服务'), findsOneWidget);
    expect(find.text('电商与生活会员'), findsOneWidget);
    expect(find.text('视频与流媒体'), findsOneWidget);
    expect(find.text('音乐与阅读'), findsOneWidget);
    expect(find.text('云存储与网盘'), findsNothing);
    expect(find.byKey(const Key('preset_expand_categories_btn')), findsOneWidget);

    // Expand categories via +
    await tester.tap(find.byKey(const Key('preset_expand_categories_btn')));
    await tester.pump();
    expect(find.text('云存储与网盘'), findsOneWidget);
    expect(find.byKey(const Key('preset_collapse_categories_btn')), findsOneWidget);

    // Select Cloud Storage and tap iCloud+ -> shows iCloud+ tiers below Service Name
    await tester.tap(find.text('云存储与网盘'));
    await tester.pump();
    await tester.ensureVisible(find.text('iCloud+'));
    await tester.tap(find.text('iCloud+'));
    await tester.pump();

    expect(find.byKey(const Key('preset_tier_bar')), findsOneWidget);
    expect(find.textContaining('50GB · ¥6/月'), findsOneWidget);
    expect(find.textContaining('200GB · ¥21/月'), findsOneWidget);
    expect(find.textContaining('2TB · ¥68/月'), findsOneWidget);
    expect(find.textContaining('6TB · ¥198/月'), findsOneWidget);
    expect(find.textContaining('12TB · ¥398/月'), findsOneWidget);

    await tester.ensureVisible(find.textContaining('2TB · ¥68/月'));
    await tester.tap(find.textContaining('2TB · ¥68/月'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, 'iCloud+ 2TB'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '68.0'), findsOneWidget);

    // Switch to 哔哩哔哩 -> tier bar dynamically switches to Bilibili tiers
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('视频与流媒体'));
    await tester.tap(find.text('视频与流媒体'));
    await tester.pump();
    await tester.ensureVisible(find.text('哔哩哔哩'));
    await tester.tap(find.text('哔哩哔哩'));
    await tester.pump();
    expect(find.textContaining('电视大会员 · ¥35/月'), findsOneWidget);
    expect(find.textContaining('2TB · ¥68/月'), findsNothing);

    // Switch to By Company -> shows alphabetical company headers with their presets underneath
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('按公司'));
    await tester.tap(find.text('按公司'));
    await tester.pumpAndSettle();
    expect(find.text('Adobe'), findsOneWidget);
    expect(find.text('阿里巴巴'), findsOneWidget);

    final adobeTop = tester.getTopLeft(find.text('Adobe')).dy;
    final alibabaTop = tester.getTopLeft(find.text('阿里巴巴')).dy;
    expect(adobeTop, lessThan(alibabaTop));

    await tester.scrollUntilVisible(
      find.text('Apple'),
      150,
      scrollable: find.descendant(
        of: find.byKey(const Key('preset_company_list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Apple'));
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Apple One'), findsOneWidget);
    expect(find.text('Apple Music'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Settings displays Categories and Payment Methods as two separate items', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('分类管理'), 200);
    expect(find.text('分类管理'), findsOneWidget);
    expect(find.text('付款方式管理'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Settings reveals WebDAV config panel and Smart Integrations section', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap WebDAV radio option to reveal WebDAV fields
    await tester.tap(find.text('WebDAV 网盘同步'));
    await tester.pumpAndSettle();
    expect(find.text('WebDAV 地址'), findsOneWidget);
    expect(find.text('保存并立即同步'), findsOneWidget);

    // Scroll to Smart Integrations section
    await tester.scrollUntilVisible(
      find.text('智能录入与服务端增强'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('NAS 全渠道推送（Bark / Webhook / 邮件）'), findsOneWidget);
    expect(find.text('AI 截图与账单识别配置'), findsOneWidget);
    expect(find.text('NAS 邮箱账单自动扫描 (IMAP)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('AiImportScreen parses pasted bill text offline without API key', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const AiImportScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'Apple 收据：iCloud+ 200GB 每月自动续费 ¥21.00',
    );
    await tester.pump();

    await tester.tap(find.text('开始智能识别'));
    await tester.pumpAndSettle();

    expect(find.text('识别结果预览'), findsOneWidget);
    expect(find.text('¥21.00 CNY · 1 month'), findsOneWidget);
    expect(find.text('预填到订阅表单'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('SubscriptionFormScreen hides multi-tier card for Google AI, shows for Baidu Pan, collapses discounts & billing options by default, and renders taller company list', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SubscriptionFormScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Multi-tier card is hidden by default and remains hidden for Google AI
    expect(find.text('多等级会员 / 顺延队列'), findsNothing);
    await tester.tap(find.text('Google AI'));
    await tester.pumpAndSettle();
    expect(find.text('多等级会员 / 顺延队列'), findsNothing);

    // 2. Discounts, carpool & initial payment options are collapsed by default under 更多费用与记账选项
    await tester.scrollUntilVisible(
      find.byKey(const Key('advanced_pricing_toggle')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('更多费用与记账选项'), findsOneWidget);
    expect(find.text('首期特价 / 续费调价'), findsNothing);
    expect(find.text('每期代金券 / 抵扣'), findsNothing);
    expect(find.text('家庭车 / 拼车 AA 分摊'), findsNothing);
    expect(find.text('同时记一笔已付款记录'), findsNothing);

    await tester.tap(find.byKey(const Key('advanced_pricing_toggle')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('同时记一笔已付款记录'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('首期特价 / 续费调价'), findsOneWidget);
    expect(find.text('每期代金券 / 抵扣'), findsOneWidget);
    expect(find.text('家庭车 / 拼车 AA 分摊'), findsOneWidget);
    expect(find.text('同时记一笔已付款记录'), findsOneWidget);

    // 3. Selecting Baidu Pan (stacked tiers) reveals Multi-Tier card
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('preset_expand_categories_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('preset_expand_categories_btn')));
    await tester.pump();
    await tester.tap(find.text('云存储与网盘'));
    await tester.pump();
    await tester.ensureVisible(find.text('百度网盘'));
    await tester.tap(find.text('百度网盘'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('多等级会员 / 顺延队列'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('多等级会员 / 顺延队列'), findsOneWidget);

    // 4. Switching to "按公司" renders taller list container (>= 480px)
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('按公司'));
    await tester.tap(find.text('按公司'));
    await tester.pumpAndSettle();
    final companyListBox = tester.getSize(find.byKey(const Key('preset_company_list')));
    expect(companyListBox.height, greaterThanOrEqualTo(480.0));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('PresetSourcesScreen renders built-in presets summary and import/subscribe actions', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const PresetSourcesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('预设模板库与订阅源'), findsOneWidget);
    expect(find.text('内置离线模板库'), findsOneWidget);
    expect(find.text('订阅远程地址'), findsOneWidget);
    expect(find.text('导入 YAML / JSON'), findsOneWidget);
    expect(find.text('导出示例 YAML'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Currency flags render, non-preset custom icon is clickable, URL auto-fetches without manual button, and expanded SwitchListTiles are non-dense', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(platform: TargetPlatform.windows),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SubscriptionFormScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Currency dropdown shows vector flag icon
    expect(find.byType(CurrencyFlagIcon), findsWidgets);

    // 2. Custom icon trigger is shown when no preset is selected, and opens sheet on tap
    expect(find.byKey(const Key('custom_icon_picker_trigger')), findsOneWidget);
    await tester.tap(find.byKey(const Key('custom_icon_picker_trigger')));
    await tester.pumpAndSettle();
    expect(find.text('自定义图标'), findsOneWidget);
    expect(find.text('从本地选择图片'), findsOneWidget);
    Navigator.of(tester.element(find.text('从本地选择图片'))).pop();
    await tester.pumpAndSettle();

    // Selecting a preset hides custom icon trigger
    await tester.tap(find.text('ChatGPT'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom_icon_picker_trigger')), findsNothing);

    // Clearing name restores non-preset state
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom_icon_picker_trigger')), findsOneWidget);

    // 3. Manual fetch icon button next to URL is removed; typing URL triggers debounce safely
    expect(find.byTooltip('从官网自动拉取产品图标'), findsNothing);
    final urlField = find.widgetWithText(TextFormField, '官网 / 退订链接（可选）');
    await tester.scrollUntilVisible(
      urlField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(urlField, 'https://example.com');
    await tester.pump(const Duration(milliseconds: 650));

    // 4. Expanded 更多费用与记账选项 SwitchListTiles do not force dense: true
    await tester.scrollUntilVisible(
      find.byKey(const Key('advanced_pricing_toggle')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('advanced_pricing_toggle')));
    await tester.pumpAndSettle();

    final switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    for (final sw in switches) {
      expect(sw.dense, isNot(true));
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Settings base currency dropdown renders CurrencyFlagIcon', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('主统计币种'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(CurrencyFlagIcon), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });
}
