import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/transfer/data_transfer_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  test('JSON and CSV export/import round-trip cleanly', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final now = DateTime.now().millisecondsSinceEpoch;

    await sourceDb.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-exp-1',
        name: 'Netflix 家庭车',
        price: 93.0,
        currency: const Value('HKD'),
        isShared: const Value(true),
        totalSeats: const Value(4),
        mySeats: const Value(1),
        startDate: '2026-01-01',
        nextBillingDate: const Value('2026-12-20'),
        tiersJson: const Value(
          '[{"name":"SVIP","expires_at":"2027-12-18","defer_on_higher_renew":true,"notify_enabled":true}]',
        ),
        notes: const Value('4K, 车友AA'),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );

    final jsonBackup = await DataTransferService.exportJson(sourceDb);
    final csvExport = await DataTransferService.exportCsv(sourceDb);
    await sourceDb.close();

    final targetDb = AppDatabase(NativeDatabase.memory());
    final importedJsonCount =
        await DataTransferService.importJson(targetDb, jsonBackup);
    expect(importedJsonCount, 1);

    final subsFromJson = await targetDb.getAllNonDeletedSubscriptions();
    expect(subsFromJson.first.name, 'Netflix 家庭车');
    expect(subsFromJson.first.isShared, isTrue);
    expect(subsFromJson.first.notes, '4K, 车友AA');
    expect(subsFromJson.first.tiersJson, contains('SVIP'));

    final csvDb = AppDatabase(NativeDatabase.memory());
    final importedCsvCount =
        await DataTransferService.importCsv(csvDb, csvExport);
    expect(importedCsvCount, 1);
    final subsFromCsv = await csvDb.getAllNonDeletedSubscriptions();
    expect(subsFromCsv.first.name, 'Netflix 家庭车');
    expect(subsFromCsv.first.currency, 'HKD');
    expect(subsFromCsv.first.tiersJson, contains('SVIP'));

    await targetDb.close();
    await csvDb.close();
  });
}
