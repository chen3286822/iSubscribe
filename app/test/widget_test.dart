import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/app.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/theme/app_theme.dart';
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
    expect(find.text('ChatGPT Plus'), findsOneWidget);
    expect(find.textContaining('全部模板'), findsOneWidget);

    await tester.tap(find.text('ChatGPT Plus'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, 'ChatGPT Plus'), findsOneWidget);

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
    expect(find.text('哔哩哔哩大会员'), findsOneWidget);

    await tester.ensureVisible(find.text('哔哩哔哩大会员'));
    await tester.tap(find.text('哔哩哔哩大会员'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, '哔哩哔哩大会员'), findsOneWidget);
    expect(find.text('匹配预设模板（点击一键填充）'), findsNothing);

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
}
