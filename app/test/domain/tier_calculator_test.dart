import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/domain/billing_calculator.dart';
import 'package:isubscribe/core/domain/currency_converter.dart';
import 'package:isubscribe/core/domain/tier_calculator.dart';

void main() {
  final tencentTiers = [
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
  ];

  test('resolves Tencent Video SVIP active and VIP queued with 29-day relay', () {
    final res = TierCalculator.resolve(
      tencentTiers,
      asOf: DateTime(2026, 12, 6),
    );

    expect(res.activeEntry, isNotNull);
    expect(res.activeEntry!.tier.name, 'SVIP');
    expect(res.activeEntry!.state, TierState.active);
    expect(res.activeEntry!.effectiveDays, 377);

    expect(res.queuedEntries.length, 1);
    expect(res.queuedEntries.first.tier.name, 'VIP');
    expect(res.queuedEntries.first.state, TierState.queued);
    expect(res.queuedEntries.first.effectiveStart, DateTime(2027, 12, 18));
    expect(res.queuedEntries.first.effectiveDays, 29);

    expect(res.nextTierAfter(0)?.tier.name, 'VIP');
    expect(res.nextTierAfter(1), isNull);
    expect(res.primaryNextDate, DateTime(2027, 12, 18));
    expect(res.finalExpiresAt, DateTime(2028, 1, 16));
  });

  test('auto-transitions to VIP after SVIP expires', () {
    final res = TierCalculator.resolve(
      tencentTiers,
      asOf: DateTime(2027, 12, 19),
    );

    expect(res.entries[0].state, TierState.expired);
    expect(res.activeEntry, isNotNull);
    expect(res.activeEntry!.tier.name, 'VIP');
    expect(res.activeEntry!.effectiveDays, 28);
    expect(res.primaryNextDate, DateTime(2028, 1, 16));
  });

  test('renewing SVIP by 1 year defers VIP by 1 calendar year', () {
    final updated = TierCalculator.renewTier(
      tencentTiers,
      tierIndex: 0,
      cycleUnit: 'year',
      cycleCount: 1,
      asOf: DateTime(2026, 12, 6),
    );

    expect(updated[0].expiresAt, DateTime(2028, 12, 18));
    expect(updated[1].expiresAt, DateTime(2029, 1, 16));
  });

  test('renewing VIP by 1 month only extends VIP without touching SVIP', () {
    final updated = TierCalculator.renewTier(
      tencentTiers,
      tierIndex: 1,
      cycleUnit: 'month',
      cycleCount: 1,
      asOf: DateTime(2026, 12, 6),
    );

    expect(updated[0].expiresAt, DateTime(2027, 12, 18));
    expect(updated[1].expiresAt, DateTime(2028, 2, 16));
  });

  test('renewing expired SVIP while VIP is active freezes and defers VIP', () {
    final updated = TierCalculator.renewTier(
      tencentTiers,
      tierIndex: 0,
      cycleUnit: 'month',
      cycleCount: 1,
      asOf: DateTime(2027, 12, 25),
    );

    expect(updated[0].expiresAt, DateTime(2028, 1, 25));
    expect(updated[1].expiresAt, DateTime(2028, 2, 16));
  });

  test('respects deferOnHigherRenew = false on lower tier', () {
    final tiers = [
      tencentTiers[0],
      tencentTiers[1].copyWith(deferOnHigherRenew: false),
    ];

    final updated = TierCalculator.renewTier(
      tiers,
      tierIndex: 0,
      cycleUnit: 'year',
      cycleCount: 1,
      asOf: DateTime(2026, 12, 6),
    );

    expect(updated[0].expiresAt, DateTime(2028, 12, 18));
    expect(updated[1].expiresAt, DateTime(2028, 1, 16));
  });

  test('BillingCalculator projects dual tier milestones without double-counting', () {
    final converter = CurrencyConverter(
      usdRates: CurrencyConverter.defaultFallbackUsdRates,
      baseCurrency: 'CNY',
    );
    final sub = SubscriptionSnapshot(
      id: 'sub-txv',
      name: '腾讯视频',
      subscriptionType: 'recurring',
      renewalMode: 'manual',
      status: 'active',
      price: 228.0,
      currency: 'CNY',
      billingCycleUnit: 'year',
      billingCycleCount: 1,
      startDate: DateTime(2026, 1, 1),
      nextBillingDate: DateTime(2027, 12, 18),
      tiers: tencentTiers,
    );

    final events = BillingCalculator.projectEventsInRange(
      [sub],
      converter,
      from: DateTime(2026, 12, 6),
      to: DateTime(2028, 2, 1),
    );

    expect(events.length, 2);
    expect(events[0].date, DateTime(2027, 12, 18));
    expect(events[0].tierName, 'SVIP');
    expect(events[0].nextTierName, 'VIP');
    expect(events[0].countsTowardsBillingTotal, isTrue);
    expect(events[0].amountInBase, 228.0);

    expect(events[1].date, DateTime(2028, 1, 16));
    expect(events[1].tierName, 'VIP');
    expect(events[1].nextTierName, isNull);
    expect(events[1].countsTowardsBillingTotal, isFalse);
    expect(events[1].amountInBase, 0.0);
  });
}
