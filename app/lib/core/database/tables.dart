import 'package:drift/drift.dart';

class Subscriptions extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get providerKey => text().nullable()();
  TextColumn get iconName => text().withDefault(const Constant('credit_card'))();
  TextColumn get iconUrl => text().nullable()();
  TextColumn get brandColor => text().withDefault(const Constant('#007AFF'))();
  TextColumn get subscriptionType =>
      text().withDefault(const Constant('recurring'))();
  TextColumn get renewalMode => text().withDefault(const Constant('auto'))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  RealColumn get price => real()();
  RealColumn get renewalPrice => real().nullable()();
  RealColumn get voucherAmount => real().nullable()();
  TextColumn get currency => text().withDefault(const Constant('CNY'))();
  TextColumn get billingCycleUnit =>
      text().withDefault(const Constant('month'))();
  IntColumn get billingCycleCount => integer().withDefault(const Constant(1))();
  TextColumn get startDate => text()();
  TextColumn get nextBillingDate => text().nullable()();
  TextColumn get endDate => text().nullable()();
  TextColumn get trialEndDate => text().nullable()();
  RealColumn get trialPrice => real().nullable()();
  BoolColumn get isShared => boolean().withDefault(const Constant(false))();
  IntColumn get totalSeats => integer().withDefault(const Constant(1))();
  IntColumn get mySeats => integer().withDefault(const Constant(1))();
  RealColumn get myShareAmount => real().nullable()();
  TextColumn get sharedMembersJson => text().nullable()();
  TextColumn get tiersJson => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get paymentMethodId => text().nullable()();
  TextColumn get remindDaysBefore =>
      text().withDefault(const Constant('[1,3]'))();
  BoolColumn get notifyEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get url => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class BillingRecords extends Table {
  TextColumn get id => text()();
  TextColumn get subscriptionId => text()();
  TextColumn get billedDate => text()();
  RealColumn get amount => real()();
  RealColumn get myShareAmount => real()();
  TextColumn get currency => text()();
  RealColumn get rateToBase => real().withDefault(const Constant(1.0))();
  TextColumn get paymentMethodId => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('paid'))();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconName => text().withDefault(const Constant('folder'))();
  TextColumn get color => text().withDefault(const Constant('#007AFF'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentMethods extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('other'))();
  TextColumn get lastFour => text().nullable()();
  TextColumn get color => text().withDefault(const Constant('#007AFF'))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class UserSettings extends Table {
  TextColumn get id => text()();
  TextColumn get baseCurrency => text().withDefault(const Constant('CNY'))();
  RealColumn get monthlyBudget => real().nullable()();
  TextColumn get defaultRemindDaysJson =>
      text().withDefault(const Constant('[1,3]'))();
  TextColumn get customRatesJson => text().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class ExchangeRates extends Table {
  TextColumn get baseCurrency => text()();
  TextColumn get targetCurrency => text()();
  RealColumn get rate => real()();
  IntColumn get fetchedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {baseCurrency, targetCurrency};
}
