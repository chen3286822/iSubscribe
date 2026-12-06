import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../domain/billing_calculator.dart';
import '../domain/currency_converter.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Subscriptions,
    BillingRecords,
    Categories,
    PaymentMethods,
    UserSettings,
    ExchangeRates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.openDefault() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationSupportDirectory();
        final file = File(p.join(dir.path, 'isubscribe.sqlite'));
        return NativeDatabase.createInBackground(file);
      }),
    );
  }

  static const Uuid _uuid = Uuid();

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedInitialData();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(subscriptions, subscriptions.iconUrl);
            await m.addColumn(subscriptions, subscriptions.renewalPrice);
            await m.addColumn(subscriptions, subscriptions.voucherAmount);
            await _seedCategoriesAndPayments(insertOnlyIfMissing: true);
          }
        },
      );

  Future<void> _seedInitialData() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _seedCategoriesAndPayments(insertOnlyIfMissing: false);

    await into(userSettings).insertOnConflictUpdate(
      UserSettingsCompanion.insert(
        id: 'default-settings',
        baseCurrency: const Value('CNY'),
        defaultRemindDaysJson: const Value('[1,3]'),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );

    for (final entry in CurrencyConverter.defaultFallbackUsdRates.entries) {
      await into(exchangeRates).insertOnConflictUpdate(
        ExchangeRatesCompanion.insert(
          baseCurrency: 'USD',
          targetCurrency: entry.key,
          rate: entry.value,
          fetchedAtMs: now,
        ),
      );
    }
  }

  Future<void> _seedCategoriesAndPayments({
    required bool insertOnlyIfMissing,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final mode = insertOnlyIfMissing
        ? InsertMode.insertOrIgnore
        : InsertMode.insertOrReplace;

    final defaultCategories = [
      ('cat-ai', 'AI 服务', 'sparkles', '#10A37F', 1),
      ('cat-tools', '效率与工具', 'apps', '#5856D6', 2),
      ('cat-security', '安全与隐私', 'lock', '#0572EC', 3),
      ('cat-cloud', '云存储与网盘', 'cloud', '#007AFF', 4),
      ('cat-entertainment', '视频与流媒体', 'film', '#E50914', 5),
      ('cat-music-reading', '音乐与阅读', 'music', '#FA243C', 6),
      ('cat-shopping', '电商与生活会员', 'bag', '#FF9500', 7),
      ('cat-gaming', '游戏与加速', 'game', '#107C10', 8),
      ('cat-network', '服务器与域名', 'server', '#0EA5E9', 9),
      ('cat-telecom', '通讯与宽带', 'wifi', '#0284C7', 10),
      ('cat-other', '其他', 'folder', '#8E8E93', 99),
    ];

    for (final cat in defaultCategories) {
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: cat.$1,
          name: cat.$2,
          iconName: Value(cat.$3),
          color: Value(cat.$4),
          sortOrder: Value(cat.$5),
          createdAtMs: now,
          updatedAtMs: now,
          isDirty: const Value(true),
        ),
        mode: mode,
      );
    }

    final defaultPayments = [
      ('pm-alipay', '支付宝', 'alipay', '#1677FF'),
      ('pm-wechat', '微信支付', 'wechat', '#07C160'),
      ('pm-apple', 'Apple Pay', 'apple_pay', '#1D1D1F'),
      ('pm-apple-balance', 'Apple 账户余额', 'apple_balance', '#5E5CE6'),
      ('pm-card', '信用卡 / Visa', 'card', '#5856D6'),
      ('pm-voucher', '代金券 / 抵扣券', 'voucher', '#FF9500'),
      ('pm-other', '其他', 'other', '#8E8E93'),
    ];

    for (final pm in defaultPayments) {
      await into(paymentMethods).insert(
        PaymentMethodsCompanion.insert(
          id: pm.$1,
          name: pm.$2,
          type: Value(pm.$3),
          color: Value(pm.$4),
          createdAtMs: now,
          updatedAtMs: now,
          isDirty: const Value(true),
        ),
        mode: mode,
      );
    }
  }

  // --- Reactive Streams ---

  Stream<List<Subscription>> watchActiveSubscriptions() {
    return (select(subscriptions)
          ..where((t) => t.deletedAtMs.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.nextBillingDate),
            (t) => OrderingTerm.desc(t.updatedAtMs),
          ]))
        .watch();
  }

  Stream<Subscription?> watchSubscription(String id) {
    return (select(subscriptions)
          ..where((t) => t.id.equals(id) & t.deletedAtMs.isNull()))
        .watchSingleOrNull();
  }

  Stream<List<BillingRecord>> watchBillingRecords({String? subscriptionId}) {
    final query = select(billingRecords)
      ..where((t) => t.deletedAtMs.isNull());
    if (subscriptionId != null) {
      query.where((t) => t.subscriptionId.equals(subscriptionId));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.billedDate)]);
    return query.watch();
  }

  Stream<List<Category>> watchCategories() {
    return (select(categories)
          ..where((t) => t.deletedAtMs.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Stream<List<PaymentMethod>> watchPaymentMethods() {
    return (select(paymentMethods)
          ..where((t) => t.deletedAtMs.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Stream<UserSetting?> watchSettings() {
    return (select(userSettings)
          ..where((t) => t.deletedAtMs.isNull())
          ..limit(1))
        .watchSingleOrNull();
  }

  Stream<List<ExchangeRate>> watchExchangeRates() {
    return (select(exchangeRates)..where((t) => t.baseCurrency.equals('USD')))
        .watch();
  }

  // --- Queries & Mutations ---

  Future<List<Subscription>> getAllNonDeletedSubscriptions() {
    return (select(subscriptions)..where((t) => t.deletedAtMs.isNull())).get();
  }

  Future<List<BillingRecord>> getAllNonDeletedBillingRecords() {
    return (select(billingRecords)..where((t) => t.deletedAtMs.isNull())).get();
  }

  Future<List<Category>> getAllNonDeletedCategories() {
    return (select(categories)..where((t) => t.deletedAtMs.isNull())).get();
  }

  Future<List<PaymentMethod>> getAllNonDeletedPaymentMethods() {
    return (select(paymentMethods)..where((t) => t.deletedAtMs.isNull())).get();
  }

  Future<List<Subscription>> getAllSubscriptionsIncludingDeleted() =>
      select(subscriptions).get();

  Future<List<BillingRecord>> getAllBillingRecordsIncludingDeleted() =>
      select(billingRecords).get();

  Future<List<Category>> getAllCategoriesIncludingDeleted() =>
      select(categories).get();

  Future<List<PaymentMethod>> getAllPaymentMethodsIncludingDeleted() =>
      select(paymentMethods).get();

  Future<List<UserSetting>> getAllUserSettingsIncludingDeleted() =>
      select(userSettings).get();

  Future<UserSetting> getOrCreateSettings() async {
    final existing = await (select(userSettings)
          ..where((t) => t.deletedAtMs.isNull())
          ..limit(1))
        .getSingleOrNull();
    if (existing != null) return existing;
    final now = DateTime.now().millisecondsSinceEpoch;
    final created = UserSetting(
      id: 'default-settings',
      baseCurrency: 'CNY',
      monthlyBudget: null,
      defaultRemindDaysJson: '[1,3]',
      customRatesJson: null,
      createdAtMs: now,
      updatedAtMs: now,
      deletedAtMs: null,
      isDirty: true,
    );
    await into(userSettings).insertOnConflictUpdate(created);
    return created;
  }

  Future<Map<String, double>> getUsdRatesMap() async {
    final rows = await (select(exchangeRates)
          ..where((t) => t.baseCurrency.equals('USD')))
        .get();
    final map = <String, double>{...CurrencyConverter.defaultFallbackUsdRates};
    for (final row in rows) {
      if (row.rate > 0) {
        map[row.targetCurrency] = row.rate;
      }
    }
    return map;
  }

  Future<CurrencyConverter> buildCurrencyConverter() async {
    final settings = await getOrCreateSettings();
    final rates = await getUsdRatesMap();
    final custom = <String, double>{};
    if (settings.customRatesJson != null &&
        settings.customRatesJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(settings.customRatesJson!) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final val = (entry.value as num?)?.toDouble();
          if (val != null && val > 0) {
            custom[entry.key.toUpperCase()] = val;
          }
        }
      } catch (_) {}
    }
    return CurrencyConverter(
      usdRates: rates,
      customRatesToBase: custom,
      baseCurrency: settings.baseCurrency,
    );
  }

  Future<void> upsertSubscription(SubscriptionsCompanion entry) async {
    await into(subscriptions).insertOnConflictUpdate(entry);
  }

  Future<void> softDeleteSubscription(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(subscriptions)..where((t) => t.id.equals(id))).write(
      SubscriptionsCompanion(
        deletedAtMs: Value(now),
        updatedAtMs: Value(now),
        isDirty: const Value(true),
      ),
    );
  }

  /// Snapshots the initial purchase payment into [billingRecords] without advancing [nextBillingDate]
  /// or clearing [renewalPrice] (used when creating a promo/intro subscription).
  Future<void> recordInitialPayment(Subscription sub) async {
    final converter = await buildCurrencyConverter();
    final snap = toSubscriptionSnapshot(sub);
    final draft = BillingCalculator.createBillingSnapshot(
      snap,
      converter,
      billedDate: snap.startDate,
      useRenewalPrice: false,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final voucherNote = (sub.voucherAmount != null && sub.voucherAmount! > 0)
        ? '代金券抵扣 ${sub.voucherAmount!.toStringAsFixed(2)} ${sub.currency}'
        : null;

    await into(billingRecords).insert(
      BillingRecordsCompanion.insert(
        id: _uuid.v4(),
        subscriptionId: sub.id,
        billedDate: formatDate(draft.billedDate),
        amount: draft.amount,
        myShareAmount: draft.myShareAmount,
        currency: draft.currency,
        rateToBase: Value(draft.rateToBase),
        paymentMethodId: Value(draft.paymentMethodId),
        status: const Value('paid'),
        notes: Value(voucherNote),
        createdAtMs: now,
        updatedAtMs: now,
        isDirty: const Value(true),
      ),
    );
  }

  /// Snapshots the renewal payment into [billingRecords], promotes [renewalPrice] if set,
  /// and advances [nextBillingDate] when recurring.
  Future<void> recordPayment(Subscription sub, {DateTime? billedDate}) async {
    final converter = await buildCurrencyConverter();
    final snap = toSubscriptionSnapshot(sub);
    final draft = BillingCalculator.createBillingSnapshot(
      snap,
      converter,
      billedDate: billedDate,
      useRenewalPrice: true,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final voucherNote = (sub.voucherAmount != null && sub.voucherAmount! > 0)
        ? '代金券抵扣 ${sub.voucherAmount!.toStringAsFixed(2)} ${sub.currency}'
        : null;

    await transaction(() async {
      await into(billingRecords).insert(
        BillingRecordsCompanion.insert(
          id: _uuid.v4(),
          subscriptionId: sub.id,
          billedDate: formatDate(draft.billedDate),
          amount: draft.amount,
          myShareAmount: draft.myShareAmount,
          currency: draft.currency,
          rateToBase: Value(draft.rateToBase),
          paymentMethodId: Value(draft.paymentMethodId),
          status: const Value('paid'),
          notes: Value(voucherNote),
          createdAtMs: now,
          updatedAtMs: now,
          isDirty: const Value(true),
        ),
      );

      if (sub.subscriptionType != 'one_time' && sub.billingCycleUnit != 'once') {
        final currentNext = parseDate(sub.nextBillingDate) ?? draft.billedDate;
        final next = BillingCalculator.advanceBillingDate(
          currentNext,
          sub.billingCycleUnit,
          sub.billingCycleCount,
        );
        await (update(subscriptions)..where((t) => t.id.equals(sub.id))).write(
          SubscriptionsCompanion(
            price: sub.renewalPrice != null
                ? Value(sub.renewalPrice!)
                : const Value.absent(),
            renewalPrice: sub.renewalPrice != null
                ? const Value(null)
                : const Value.absent(),
            nextBillingDate: Value(formatDate(next)),
            subscriptionType: sub.subscriptionType == 'trial'
                ? const Value('recurring')
                : const Value.absent(),
            updatedAtMs: Value(now),
            isDirty: const Value(true),
          ),
        );
      }
    });
  }

  Future<void> upsertBillingRecord(BillingRecordsCompanion entry) async {
    await into(billingRecords).insertOnConflictUpdate(entry);
  }

  Future<void> upsertCategory(CategoriesCompanion entry) async {
    await into(categories).insertOnConflictUpdate(entry);
  }

  Future<void> softDeleteCategory(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        deletedAtMs: Value(now),
        updatedAtMs: Value(now),
        isDirty: const Value(true),
      ),
    );
  }

  Future<void> upsertPaymentMethod(PaymentMethodsCompanion entry) async {
    await into(paymentMethods).insertOnConflictUpdate(entry);
  }

  Future<void> softDeletePaymentMethod(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(paymentMethods)..where((t) => t.id.equals(id))).write(
      PaymentMethodsCompanion(
        deletedAtMs: Value(now),
        updatedAtMs: Value(now),
        isDirty: const Value(true),
      ),
    );
  }

  Future<void> saveSettings({
    String? baseCurrency,
    double? monthlyBudget,
    bool clearBudget = false,
    String? defaultRemindDaysJson,
    String? customRatesJson,
  }) async {
    final current = await getOrCreateSettings();
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(userSettings).insertOnConflictUpdate(
      UserSettingsCompanion.insert(
        id: current.id,
        baseCurrency: Value(baseCurrency ?? current.baseCurrency),
        monthlyBudget:
            clearBudget ? const Value(null) : Value(monthlyBudget ?? current.monthlyBudget),
        defaultRemindDaysJson:
            Value(defaultRemindDaysJson ?? current.defaultRemindDaysJson),
        customRatesJson: Value(customRatesJson ?? current.customRatesJson),
        createdAtMs: current.createdAtMs,
        updatedAtMs: now,
        deletedAtMs: Value(current.deletedAtMs),
        isDirty: const Value(true),
      ),
    );
  }

  Future<void> saveExchangeRates(Map<String, double> usdRates, int fetchedAtMs) async {
    await transaction(() async {
      for (final entry in usdRates.entries) {
        if (entry.value <= 0) continue;
        await into(exchangeRates).insertOnConflictUpdate(
          ExchangeRatesCompanion.insert(
            baseCurrency: 'USD',
            targetCurrency: entry.key.toUpperCase(),
            rate: entry.value,
            fetchedAtMs: fetchedAtMs,
          ),
        );
      }
    });
  }

  // --- Sync Support ---

  Future<List<Subscription>> getDirtySubscriptions() =>
      (select(subscriptions)..where((t) => t.isDirty.equals(true))).get();

  Future<List<BillingRecord>> getDirtyBillingRecords() =>
      (select(billingRecords)..where((t) => t.isDirty.equals(true))).get();

  Future<List<Category>> getDirtyCategories() =>
      (select(categories)..where((t) => t.isDirty.equals(true))).get();

  Future<List<PaymentMethod>> getDirtyPaymentMethods() =>
      (select(paymentMethods)..where((t) => t.isDirty.equals(true))).get();

  Future<List<UserSetting>> getDirtyUserSettings() =>
      (select(userSettings)..where((t) => t.isDirty.equals(true))).get();

  Future<void> clearDirtyFlags({
    List<String> subscriptionIds = const [],
    List<String> billingRecordIds = const [],
    List<String> categoryIds = const [],
    List<String> paymentMethodIds = const [],
    List<String> userSettingIds = const [],
  }) async {
    await transaction(() async {
      if (subscriptionIds.isNotEmpty) {
        await (update(subscriptions)..where((t) => t.id.isIn(subscriptionIds)))
            .write(const SubscriptionsCompanion(isDirty: Value(false)));
      }
      if (billingRecordIds.isNotEmpty) {
        await (update(billingRecords)..where((t) => t.id.isIn(billingRecordIds)))
            .write(const BillingRecordsCompanion(isDirty: Value(false)));
      }
      if (categoryIds.isNotEmpty) {
        await (update(categories)..where((t) => t.id.isIn(categoryIds)))
            .write(const CategoriesCompanion(isDirty: Value(false)));
      }
      if (paymentMethodIds.isNotEmpty) {
        await (update(paymentMethods)..where((t) => t.id.isIn(paymentMethodIds)))
            .write(const PaymentMethodsCompanion(isDirty: Value(false)));
      }
      if (userSettingIds.isNotEmpty) {
        await (update(userSettings)..where((t) => t.id.isIn(userSettingIds)))
            .write(const UserSettingsCompanion(isDirty: Value(false)));
      }
    });
  }

  Future<void> applySyncedBundle({
    List<Subscription> remoteSubscriptions = const [],
    List<BillingRecord> remoteBillingRecords = const [],
    List<Category> remoteCategories = const [],
    List<PaymentMethod> remotePaymentMethods = const [],
    List<UserSetting> remoteUserSettings = const [],
  }) async {
    await transaction(() async {
      for (final item in remoteCategories) {
        final local = await (select(categories)..where((t) => t.id.equals(item.id)))
            .getSingleOrNull();
        if (local == null || item.updatedAtMs >= local.updatedAtMs) {
          await into(categories).insertOnConflictUpdate(item.copyWith(isDirty: false));
        }
      }
      for (final item in remotePaymentMethods) {
        final local = await (select(paymentMethods)..where((t) => t.id.equals(item.id)))
            .getSingleOrNull();
        if (local == null || item.updatedAtMs >= local.updatedAtMs) {
          await into(paymentMethods).insertOnConflictUpdate(item.copyWith(isDirty: false));
        }
      }
      for (final item in remoteUserSettings) {
        final local = await (select(userSettings)..where((t) => t.id.equals(item.id)))
            .getSingleOrNull();
        if (local == null || item.updatedAtMs >= local.updatedAtMs) {
          await into(userSettings).insertOnConflictUpdate(item.copyWith(isDirty: false));
        }
      }
      for (final item in remoteSubscriptions) {
        final local = await (select(subscriptions)..where((t) => t.id.equals(item.id)))
            .getSingleOrNull();
        if (local == null || item.updatedAtMs >= local.updatedAtMs) {
          await into(subscriptions).insertOnConflictUpdate(item.copyWith(isDirty: false));
        }
      }
      for (final item in remoteBillingRecords) {
        final local = await (select(billingRecords)..where((t) => t.id.equals(item.id)))
            .getSingleOrNull();
        if (local == null || item.updatedAtMs >= local.updatedAtMs) {
          await into(billingRecords).insertOnConflictUpdate(item.copyWith(isDirty: false));
        }
      }
    });
  }

  // --- Helpers ---

  static SubscriptionSnapshot toSubscriptionSnapshot(Subscription sub) {
    return SubscriptionSnapshot(
      id: sub.id,
      name: sub.name,
      subscriptionType: sub.subscriptionType,
      renewalMode: sub.renewalMode,
      status: sub.status,
      price: sub.price,
      renewalPrice: sub.renewalPrice,
      voucherAmount: sub.voucherAmount,
      currency: sub.currency,
      billingCycleUnit: sub.billingCycleUnit,
      billingCycleCount: sub.billingCycleCount,
      startDate: parseDate(sub.startDate) ?? DateTime.now(),
      nextBillingDate: parseDate(sub.nextBillingDate),
      endDate: parseDate(sub.endDate),
      trialEndDate: parseDate(sub.trialEndDate),
      trialPrice: sub.trialPrice,
      isShared: sub.isShared,
      totalSeats: sub.totalSeats,
      mySeats: sub.mySeats,
      myShareAmount: sub.myShareAmount,
      categoryId: sub.categoryId,
      paymentMethodId: sub.paymentMethodId,
      iconName: sub.iconName,
      iconUrl: sub.iconUrl,
      url: sub.url,
      brandColor: sub.brandColor,
    );
  }

  static DateTime? parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static String formatDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }
}
