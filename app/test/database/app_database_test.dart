import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default categories, payment methods, settings, and fallback rates', () async {
    final cats = await db.getAllNonDeletedCategories();
    final methods = await db.getAllNonDeletedPaymentMethods();
    final settings = await db.getOrCreateSettings();
    final rates = await db.getUsdRatesMap();

    expect(cats.length, greaterThanOrEqualTo(10));
    expect(cats.any((c) => c.id == 'cat-security'), isTrue);
    expect(cats.any((c) => c.id == 'cat-tools'), isTrue);
    expect(methods.length, greaterThanOrEqualTo(6));
    expect(methods.any((m) => m.id == 'pm-apple-balance'), isTrue);
    expect(methods.any((m) => m.id == 'pm-voucher'), isTrue);
    expect(settings.baseCurrency, 'CNY');
    expect(rates['USD'], 1.0);
    expect(rates['CNY'], greaterThan(0));
  });

  test('supports initial promo snapshot and promotes renewalPrice on renewal payment', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-promo-1',
        name: 'Google AI Pro',
        price: 99.0,
        renewalPrice: const Value(199.0),
        currency: const Value('USD'),
        billingCycleUnit: const Value('year'),
        billingCycleCount: const Value(1),
        startDate: '2026-11-28',
        nextBillingDate: const Value('2027-11-28'),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );

    final created = (await db.getAllNonDeletedSubscriptions())
        .firstWhere((e) => e.id == 'sub-promo-1');
    await db.recordInitialPayment(created);

    var recs = await db.getAllNonDeletedBillingRecords();
    expect(recs.length, 1);
    expect(recs.first.amount, 99.0);

    // Next renewal logs $199 and promotes price to $199 while clearing renewalPrice
    await db.recordPayment(created);
    recs = await db.getAllNonDeletedBillingRecords();
    expect(recs.length, 2);
    expect(recs.any((r) => r.amount == 199.0), isTrue);

    final afterRenewal = (await db.getAllNonDeletedSubscriptions())
        .firstWhere((e) => e.id == 'sub-promo-1');
    expect(afterRenewal.price, 199.0);
    expect(afterRenewal.renewalPrice, isNull);
    expect(afterRenewal.nextBillingDate, '2028-11-28');
  });

  test('tracks dirty state, records payment snapshot, and soft-deletes with tombstone', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-db-1',
        name: 'ChatGPT Plus',
        price: 20.0,
        currency: const Value('USD'),
        billingCycleUnit: const Value('month'),
        billingCycleCount: const Value(1),
        startDate: '2026-01-01',
        nextBillingDate: const Value('2026-12-10'),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );

    final dirtyBefore = await db.getDirtySubscriptions();
    expect(dirtyBefore.map((e) => e.id), contains('sub-db-1'));

    final sub = dirtyBefore.firstWhere((e) => e.id == 'sub-db-1');
    await db.recordPayment(sub);

    final records = await db.getAllNonDeletedBillingRecords();
    expect(records.length, 1);
    expect(records.first.amount, 20.0);
    expect(records.first.rateToBase, greaterThan(1.0));

    final updatedSub = (await db.getAllNonDeletedSubscriptions())
        .firstWhere((e) => e.id == 'sub-db-1');
    expect(updatedSub.nextBillingDate, '2027-01-10');

    await db.softDeleteSubscription('sub-db-1');
    final activeList = await db.getAllNonDeletedSubscriptions();
    expect(activeList.where((e) => e.id == 'sub-db-1'), isEmpty);

    // Tombstone stays in dirty queue so sync propagates deletion.
    final dirtyAfterDelete = await db.getDirtySubscriptions();
    final tomb = dirtyAfterDelete.firstWhere((e) => e.id == 'sub-db-1');
    expect(tomb.deletedAtMs, isNotNull);
  });
}
