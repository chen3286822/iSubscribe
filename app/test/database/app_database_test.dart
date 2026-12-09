import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/domain/tier_calculator.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'seeds default categories, payment methods, settings, and fallback rates',
    () async {
      final cats = await db.getAllNonDeletedCategories();
      final methods = await db.getAllNonDeletedPaymentMethods();
      final settings = await db.getOrCreateSettings();
      final rates = await db.getUsdRatesMap();

      expect(cats.length, greaterThanOrEqualTo(10));
      expect(cats.any((c) => c.id == 'cat-security'), isTrue);
      expect(cats.any((c) => c.id == 'cat-tools'), isTrue);
      expect(cats.any((c) => c.id == 'cat-dining'), isTrue);
      expect(cats.any((c) => c.id == 'cat-fitness'), isTrue);
      expect(cats.any((c) => c.id == 'cat-social'), isTrue);
      expect(methods.length, greaterThanOrEqualTo(6));
      expect(methods.any((m) => m.id == 'pm-apple-balance'), isTrue);
      expect(methods.any((m) => m.id == 'pm-voucher'), isTrue);
      expect(settings.baseCurrency, 'CNY');
      expect(rates['USD'], 1.0);
      expect(rates['CNY'], greaterThan(0));
    },
  );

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

    final created = (await db.getAllNonDeletedSubscriptions()).firstWhere(
      (e) => e.id == 'sub-promo-1',
    );
    await db.recordInitialPayment(created);

    var recs = await db.getAllNonDeletedBillingRecords();
    expect(recs.length, 1);
    expect(recs.first.amount, 99.0);

    // Next renewal logs $199 and promotes price to $199 while clearing renewalPrice
    await db.recordPayment(created);
    recs = await db.getAllNonDeletedBillingRecords();
    expect(recs.length, 2);
    expect(recs.any((r) => r.amount == 199.0), isTrue);

    final afterRenewal = (await db.getAllNonDeletedSubscriptions()).firstWhere(
      (e) => e.id == 'sub-promo-1',
    );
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

    final updatedSub = (await db.getAllNonDeletedSubscriptions()).firstWhere(
      (e) => e.id == 'sub-db-1',
    );
    expect(updatedSub.nextBillingDate, '2027-01-10');

    await db.softDeleteSubscription('sub-db-1');
    final activeList = await db.getAllNonDeletedSubscriptions();
    expect(activeList.where((e) => e.id == 'sub-db-1'), isEmpty);

    // Tombstone stays in dirty queue so sync propagates deletion.
    final dirtyAfterDelete = await db.getDirtySubscriptions();
    final tomb = dirtyAfterDelete.firstWhere((e) => e.id == 'sub-db-1');
    expect(tomb.deletedAtMs, isNotNull);
  });

  test('recordTierRenewal updates tiersJson, defers lower tier, and logs billing record', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final tiersJson = SubscriptionTier.encodeList([
      SubscriptionTier(
        name: 'SVIP',
        expiresAt: DateTime(2027, 12, 18),
        deferOnHigherRenew: true,
        notifyEnabled: true,
      ),
      SubscriptionTier(
        name: 'VIP',
        expiresAt: DateTime(2028, 1, 16),
        deferOnHigherRenew: true,
        notifyEnabled: true,
      ),
    ]);

    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-txv-1',
        name: '腾讯视频',
        price: 228.0,
        currency: const Value('CNY'),
        billingCycleUnit: const Value('year'),
        billingCycleCount: const Value(1),
        renewalMode: const Value('manual'),
        startDate: '2026-01-01',
        nextBillingDate: const Value('2027-12-18'),
        tiersJson: Value(tiersJson),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );

    final sub = (await db.getAllNonDeletedSubscriptions()).firstWhere(
      (e) => e.id == 'sub-txv-1',
    );

    // Renew SVIP +1 year via joint bundle (0 CNY or custom split price)
    final updated = await db.recordTierRenewal(
      sub,
      tierIndex: 0,
      cycleUnit: 'year',
      cycleCount: 1,
      actualAmount: 0.0,
      billedDate: DateTime(2026, 12, 6),
      notes: '腾讯视频+JD联合年卡',
    );

    expect(updated, isNotNull);
    expect(updated!.nextBillingDate, '2028-12-18');
    expect(updated.isDirty, isTrue);
    final updatedTiers = SubscriptionTier.parseList(updated.tiersJson);
    expect(updatedTiers.length, 2);
    expect(updatedTiers[0].expiresAt, DateTime(2028, 12, 18));
    expect(updatedTiers[1].expiresAt, DateTime(2029, 1, 16));

    final recs = await db.getAllNonDeletedBillingRecords();
    final txvRec = recs.firstWhere((r) => r.subscriptionId == 'sub-txv-1');
    expect(txvRec.amount, 0.0);
    expect(txvRec.myShareAmount, 0.0);
    expect(txvRec.notes, '[SVIP +1y] 腾讯视频+JD联合年卡');
  });

  test('migrateLegacyDefaultCategories renames v1 categories while preserving custom names', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final legacyRows = [
      ('cat-entertainment', '影音娱乐', 'film', '#E50914', 1),
      ('cat-ai', 'AI 与效率', 'sparkles', '#10A37F', 2),
      ('cat-cloud', '云服务与存储', 'cloud', '#007AFF', 3),
      ('cat-shopping', '我的买买买', 'bag', '#FF9500', 4),
      ('cat-gaming', '游戏订阅', 'game', '#5856D6', 5),
      ('cat-network', '网络与服务器', 'server', '#0EA5E9', 6),
    ];
    for (final row in legacyRows) {
      await db.upsertCategory(
        CategoriesCompanion.insert(
          id: row.$1,
          name: row.$2,
          iconName: Value(row.$3),
          color: Value(row.$4),
          sortOrder: Value(row.$5),
          createdAtMs: now,
          updatedAtMs: now,
          isDirty: const Value(false),
        ),
      );
    }

    await db.migrateLegacyDefaultCategories();

    final cats = await db.getAllNonDeletedCategories();
    final byId = {for (final c in cats) c.id: c};

    expect(byId['cat-entertainment']?.name, '视频与流媒体');
    expect(byId['cat-entertainment']?.sortOrder, 5);
    expect(byId['cat-ai']?.name, 'AI 服务');
    expect(byId['cat-ai']?.sortOrder, 1);
    expect(byId['cat-cloud']?.name, '云存储与网盘');
    expect(byId['cat-cloud']?.sortOrder, 4);
    expect(byId['cat-gaming']?.name, '游戏与加速');
    expect(byId['cat-gaming']?.sortOrder, 8);
    expect(byId['cat-network']?.name, '服务器与域名');
    expect(byId['cat-network']?.sortOrder, 9);
    // User-customized name must not be overwritten.
    expect(byId['cat-shopping']?.name, '我的买买买');
    expect(byId['cat-shopping']?.sortOrder, 4);
  });

  test('merge moves billing history onto the kept subscription and tombstones the rest', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    Future<void> addSub(String id, String name) {
      return db.upsertSubscription(
        SubscriptionsCompanion.insert(
          id: id,
          name: name,
          price: 20,
          currency: const Value('USD'),
          startDate: '2026-12-09',
          createdAtMs: now,
          updatedAtMs: now,
        ),
      );
    }

    await addSub('keep', 'GPT Plus');
    await addSub('drop', 'gpt plus');
    await db
        .into(db.billingRecords)
        .insert(
          BillingRecordsCompanion.insert(
            id: 'bill-1',
            subscriptionId: 'drop',
        billedDate: '2026-12-09',
        amount: 20,
        myShareAmount: 20,
        currency: 'USD',
            createdAtMs: now,
            updatedAtMs: now,
          ),
        );

    await db.mergeSubscriptions(keepId: 'keep', dropIds: ['drop', 'keep']);

    final subs = await db.getAllNonDeletedSubscriptions();
    expect(subs.map((sub) => sub.id), ['keep']);
    final records = await db.getAllNonDeletedBillingRecords();
    expect(records, hasLength(1));
    expect(records.single.subscriptionId, 'keep');
    expect(records.single.isDirty, isTrue);

    final all = await db.getAllSubscriptionsIncludingDeleted();
    final dropped = all.firstWhere((sub) => sub.id == 'drop');
    expect(dropped.deletedAtMs, isNotNull);
    expect(dropped.isDirty, isTrue);
  });
}
