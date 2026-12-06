import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/app.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/theme/app_theme.dart';
import 'package:isubscribe/features/settings/settings_screen.dart';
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
}
