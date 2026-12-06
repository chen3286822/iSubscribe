import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/domain/currency_converter.dart';
import 'package:isubscribe/core/widget/widget_snapshot_service.dart';

void main() {
  test('WidgetSnapshotService computes monthly remaining spend and top 3 upcoming renewals', () {
    final now = DateTime(2026, 12, 10, 9, 0);
    final converter = CurrencyConverter(
      usdRates: {'USD': 1.0, 'CNY': 7.25},
      baseCurrency: 'CNY',
    );

    Subscription makeSub({
      required String id,
      required String name,
      required double price,
      required String currency,
      required String nextDate,
      String type = 'recurring',
      String? trialEndDate,
      String status = 'active',
    }) {
      return Subscription(
        id: id,
        name: name,
        providerKey: null,
        iconName: 'credit_card',
        iconUrl: null,
        brandColor: '#007AFF',
        subscriptionType: type,
        renewalMode: 'auto',
        status: status,
        price: price,
        renewalPrice: null,
        voucherAmount: null,
        currency: currency,
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: '2026-01-01',
        nextBillingDate: nextDate,
        endDate: null,
        trialEndDate: trialEndDate,
        trialPrice: null,
        isShared: false,
        totalSeats: 1,
        mySeats: 1,
        myShareAmount: null,
        sharedMembersJson: null,
        categoryId: null,
        paymentMethodId: null,
        remindDaysBefore: '[1,3]',
        notifyEnabled: true,
        url: null,
        notes: null,
        createdAtMs: 1000,
        updatedAtMs: 1000,
        deletedAtMs: null,
        isDirty: false,
      );
    }

    final subs = [
      // Due Dec 15 (within Dec, 5 days away)
      makeSub(id: '1', name: 'iCloud+', price: 68.0, currency: 'CNY', nextDate: '2026-12-15'),
      // Trial ending Dec 12 (within Dec, 2 days away)
      makeSub(
        id: '2',
        name: 'Raycast Pro',
        price: 8.0,
        currency: 'USD',
        nextDate: '2026-12-12',
        type: 'trial',
        trialEndDate: '2026-12-12',
      ),
      // Due Dec 28 (within Dec, 18 days away)
      makeSub(id: '3', name: 'Spotify', price: 18.0, currency: 'CNY', nextDate: '2026-12-28'),
      // Due Jan 5 (next month - NOT in Dec remaining, 4th upcoming so excluded from top 3)
      makeSub(id: '4', name: 'Netflix', price: 15.0, currency: 'USD', nextDate: '2027-01-05'),
      // Paused - excluded
      makeSub(id: '5', name: 'Paused', price: 99.0, currency: 'CNY', nextDate: '2026-12-11', status: 'paused'),
    ];

    final snap = WidgetSnapshotService.computeSnapshot(subs, converter, now: now);

    expect(snap.baseCurrency, 'CNY');
    expect(snap.currencySymbol, '¥');
    expect(snap.activeCount, 4);
    // Remaining in Dec: 68.0 + (8.0 * 7.25 = 58.0) + 18.0 = 144.0
    expect(snap.monthlyRemainingAmount, closeTo(144.0, 0.01));
    expect(snap.upcomingItems.length, 3);
    expect(snap.upcomingItems[0].name, 'Raycast Pro');
    expect(snap.upcomingItems[0].daysUntilDue, 2);
    expect(snap.upcomingItems[0].isTrial, isTrue);
    expect(snap.upcomingItems[1].name, 'iCloud+');
    expect(snap.upcomingItems[2].name, 'Spotify');

    // Verify JSON keys match Swift Codable contract
    final decoded = jsonDecode(snap.toJsonString()) as Map<String, dynamic>;
    expect(decoded['base_currency'], 'CNY');
    expect(decoded['monthly_remaining_amount'], closeTo(144.0, 0.01));
    expect((decoded['upcoming_items'] as List).length, 3);
  });
}
