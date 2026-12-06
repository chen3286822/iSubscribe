import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/app.dart';
import 'package:isubscribe/core/database/app_database.dart';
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

    // Confirms dashboard loads directly in default Chinese offline mode with zero login barrier.
    expect(find.text('总览'), findsAtLeastNWidgets(1));
    expect(find.text('本月预计支出'), findsOneWidget);

    // Unmount widget tree and allow Drift query-stream cleanup timers to flush.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await testDb.close();
    await tester.pump(const Duration(milliseconds: 50));
  });
}
