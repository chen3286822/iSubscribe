import 'app_database.dart';

Map<String, dynamic> subscriptionToSyncJson(Subscription s) => {
      'id': s.id,
      'name': s.name,
      'provider_key': s.providerKey,
      'icon_name': s.iconName,
      'icon_url': s.iconUrl,
      'brand_color': s.brandColor,
      'subscription_type': s.subscriptionType,
      'renewal_mode': s.renewalMode,
      'status': s.status,
      'price': s.price,
      'renewal_price': s.renewalPrice,
      'voucher_amount': s.voucherAmount,
      'currency': s.currency,
      'billing_cycle_unit': s.billingCycleUnit,
      'billing_cycle_count': s.billingCycleCount,
      'start_date': s.startDate,
      'next_billing_date': s.nextBillingDate,
      'end_date': s.endDate,
      'trial_end_date': s.trialEndDate,
      'trial_price': s.trialPrice,
      'is_shared': s.isShared ? 1 : 0,
      'total_seats': s.totalSeats,
      'my_seats': s.mySeats,
      'my_share_amount': s.myShareAmount,
      'shared_members_json': s.sharedMembersJson,
      'tiers_json': s.tiersJson,
      'category_id': s.categoryId,
      'payment_method_id': s.paymentMethodId,
      'remind_days_before': s.remindDaysBefore,
      'notify_enabled': s.notifyEnabled ? 1 : 0,
      'url': s.url,
      'notes': s.notes,
      'created_at_ms': s.createdAtMs,
      'updated_at_ms': s.updatedAtMs,
      'deleted_at_ms': s.deletedAtMs,
    };

Subscription subscriptionFromSyncJson(Map<String, dynamic> j) => Subscription(
      id: j['id'] as String,
      name: j['name'] as String,
      providerKey: j['provider_key'] as String?,
      iconName: (j['icon_name'] as String?) ?? 'credit_card',
      iconUrl: j['icon_url'] as String?,
      brandColor: (j['brand_color'] as String?) ?? '#007AFF',
      subscriptionType: (j['subscription_type'] as String?) ?? 'recurring',
      renewalMode: (j['renewal_mode'] as String?) ?? 'auto',
      status: (j['status'] as String?) ?? 'active',
      price: (j['price'] as num).toDouble(),
      renewalPrice: (j['renewal_price'] as num?)?.toDouble(),
      voucherAmount: (j['voucher_amount'] as num?)?.toDouble(),
      currency: (j['currency'] as String?) ?? 'CNY',
      billingCycleUnit: (j['billing_cycle_unit'] as String?) ?? 'month',
      billingCycleCount: (j['billing_cycle_count'] as int?) ?? 1,
      startDate: j['start_date'] as String,
      nextBillingDate: j['next_billing_date'] as String?,
      endDate: j['end_date'] as String?,
      trialEndDate: j['trial_end_date'] as String?,
      trialPrice: (j['trial_price'] as num?)?.toDouble(),
      isShared: _asBool(j['is_shared']),
      totalSeats: (j['total_seats'] as int?) ?? 1,
      mySeats: (j['my_seats'] as int?) ?? 1,
      myShareAmount: (j['my_share_amount'] as num?)?.toDouble(),
      sharedMembersJson: j['shared_members_json'] as String?,
      tiersJson: j['tiers_json'] as String?,
      categoryId: j['category_id'] as String?,
      paymentMethodId: j['payment_method_id'] as String?,
      remindDaysBefore: (j['remind_days_before'] as String?) ?? '[1,3]',
      notifyEnabled: _asBool(j['notify_enabled'], defaultValue: true),
      url: j['url'] as String?,
      notes: j['notes'] as String?,
      createdAtMs: j['created_at_ms'] as int,
      updatedAtMs: j['updated_at_ms'] as int,
      deletedAtMs: j['deleted_at_ms'] as int?,
      isDirty: false,
    );

Map<String, dynamic> billingRecordToSyncJson(BillingRecord r) => {
      'id': r.id,
      'subscription_id': r.subscriptionId,
      'billed_date': r.billedDate,
      'amount': r.amount,
      'my_share_amount': r.myShareAmount,
      'currency': r.currency,
      'rate_to_base': r.rateToBase,
      'payment_method_id': r.paymentMethodId,
      'status': r.status,
      'notes': r.notes,
      'created_at_ms': r.createdAtMs,
      'updated_at_ms': r.updatedAtMs,
      'deleted_at_ms': r.deletedAtMs,
    };

BillingRecord billingRecordFromSyncJson(Map<String, dynamic> j) => BillingRecord(
      id: j['id'] as String,
      subscriptionId: j['subscription_id'] as String,
      billedDate: j['billed_date'] as String,
      amount: (j['amount'] as num).toDouble(),
      myShareAmount: (j['my_share_amount'] as num).toDouble(),
      currency: j['currency'] as String,
      rateToBase: (j['rate_to_base'] as num?)?.toDouble() ?? 1.0,
      paymentMethodId: j['payment_method_id'] as String?,
      status: (j['status'] as String?) ?? 'paid',
      notes: j['notes'] as String?,
      createdAtMs: j['created_at_ms'] as int,
      updatedAtMs: j['updated_at_ms'] as int,
      deletedAtMs: j['deleted_at_ms'] as int?,
      isDirty: false,
    );

Map<String, dynamic> categoryToSyncJson(Category c) => {
      'id': c.id,
      'name': c.name,
      'icon_name': c.iconName,
      'color': c.color,
      'sort_order': c.sortOrder,
      'created_at_ms': c.createdAtMs,
      'updated_at_ms': c.updatedAtMs,
      'deleted_at_ms': c.deletedAtMs,
    };

Category categoryFromSyncJson(Map<String, dynamic> j) => Category(
      id: j['id'] as String,
      name: j['name'] as String,
      iconName: (j['icon_name'] as String?) ?? 'folder',
      color: (j['color'] as String?) ?? '#007AFF',
      sortOrder: (j['sort_order'] as int?) ?? 0,
      createdAtMs: j['created_at_ms'] as int,
      updatedAtMs: j['updated_at_ms'] as int,
      deletedAtMs: j['deleted_at_ms'] as int?,
      isDirty: false,
    );

Map<String, dynamic> paymentMethodToSyncJson(PaymentMethod m) => {
      'id': m.id,
      'name': m.name,
      'type': m.type,
      'last_four': m.lastFour,
      'color': m.color,
      'created_at_ms': m.createdAtMs,
      'updated_at_ms': m.updatedAtMs,
      'deleted_at_ms': m.deletedAtMs,
    };

PaymentMethod paymentMethodFromSyncJson(Map<String, dynamic> j) => PaymentMethod(
      id: j['id'] as String,
      name: j['name'] as String,
      type: (j['type'] as String?) ?? 'other',
      lastFour: j['last_four'] as String?,
      color: (j['color'] as String?) ?? '#007AFF',
      createdAtMs: j['created_at_ms'] as int,
      updatedAtMs: j['updated_at_ms'] as int,
      deletedAtMs: j['deleted_at_ms'] as int?,
      isDirty: false,
    );

Map<String, dynamic> userSettingToSyncJson(UserSetting s) => {
      'id': s.id,
      'base_currency': s.baseCurrency,
      'monthly_budget': s.monthlyBudget,
      'default_remind_days_json': s.defaultRemindDaysJson,
      'custom_rates_json': s.customRatesJson,
      'created_at_ms': s.createdAtMs,
      'updated_at_ms': s.updatedAtMs,
      'deleted_at_ms': s.deletedAtMs,
    };

UserSetting userSettingFromSyncJson(Map<String, dynamic> j) => UserSetting(
      id: j['id'] as String,
      baseCurrency: (j['base_currency'] as String?) ?? 'CNY',
      monthlyBudget: (j['monthly_budget'] as num?)?.toDouble(),
      defaultRemindDaysJson:
          (j['default_remind_days_json'] as String?) ?? '[1,3]',
      customRatesJson: j['custom_rates_json'] as String?,
      createdAtMs: j['created_at_ms'] as int,
      updatedAtMs: j['updated_at_ms'] as int,
      deletedAtMs: j['deleted_at_ms'] as int?,
      isDirty: false,
    );

bool _asBool(dynamic v, {bool defaultValue = false}) {
  if (v == null) return defaultValue;
  if (v is bool) return v;
  if (v is num) return v != 0;
  return defaultValue;
}
