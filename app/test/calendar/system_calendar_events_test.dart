import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/calendar/system_calendar_events.dart';
import 'package:isubscribe/core/domain/billing_calculator.dart';
import 'package:isubscribe/core/domain/tier_calculator.dart';

void main() {
  final today = DateTime(2026, 12, 9);

  CalendarSyncSubscription sub({
    String id = 'sub-1',
    String name = 'Netflix',
    String status = 'active',
    String subscriptionType = 'recurring',
    String renewalMode = 'auto',
    double price = 68,
    double? renewalPrice,
    double? myShareAmount,
    String currency = 'CNY',
    String unit = 'month',
    int count = 1,
    DateTime? nextBillingDate,
    DateTime? trialEndDate,
    bool isShared = false,
    int totalSeats = 1,
    int mySeats = 1,
    bool notifyEnabled = true,
    List<int> remindDays = const [1, 3],
    String? notes,
    List<SubscriptionTier> tiers = const [],
  }) {
    return CalendarSyncSubscription(
      snapshot: SubscriptionSnapshot(
        id: id,
        name: name,
        subscriptionType: subscriptionType,
        renewalMode: renewalMode,
        status: status,
        price: price,
        renewalPrice: renewalPrice,
        currency: currency,
        billingCycleUnit: unit,
        billingCycleCount: count,
        startDate: DateTime(2026, 1, 1),
        nextBillingDate: nextBillingDate,
        trialEndDate: trialEndDate,
        isShared: isShared,
        totalSeats: totalSeats,
        mySeats: mySeats,
        myShareAmount: myShareAmount,
        tiers: tiers,
      ),
      notifyEnabled: notifyEnabled,
      remindDays: remindDays,
      notes: notes,
    );
  }

  test('projects a year of monthly bills and clamps month ends', () {
    final events = SystemCalendarEvents.build(
      [sub(nextBillingDate: DateTime(2026, 1, 31))],
      now: DateTime(2026, 1, 31),
      chinese: true,
    );

    expect(events.first.day, DateTime(2026, 1, 31));
    expect(events.map((event) => event.day), contains(DateTime(2026, 2, 28)));
    expect(events.last.day.isAfter(DateTime(2027, 1, 31)), isFalse);
    expect(events.any((event) => event.day == DateTime(2027, 2, 28)), isFalse);
    expect(events.first.title, '[扣费] Netflix 68.00 CNY');
    expect(events.first.token, 'sub-1/bill/20260131');
    expect(events.first.notes, contains('自动续费'));
    expect(events.first.notes, contains('每 1 月'));
    expect(events.first.alarmDaysBefore, [1, 3]);
    expect(events.first.toMap()['day'], '2026-01-31');
  });

  test('skips occurrences before today and caps daily events at 60', () {
    final skipped = SystemCalendarEvents.build(
      [sub(nextBillingDate: DateTime(2026, 11, 1))],
      now: today,
      chinese: true,
    );
    expect(skipped.any((event) => event.day == DateTime(2026, 11, 1)), isFalse);
    expect(skipped.any((event) => event.day == DateTime(2026, 12, 1)), isFalse);
    expect(skipped.first.day, DateTime(2027, 1, 1));

    final daily = SystemCalendarEvents.build(
      [
        sub(
          nextBillingDate: today,
          unit: 'day',
          renewalMode: 'manual',
          notes: '家庭账号',
        ),
      ],
      now: today,
      chinese: false,
    );
    expect(daily, hasLength(60));
    expect(daily.first.day, today);
    expect(daily.last.day, today.add(const Duration(days: 59)));
    expect(daily.first.title, '[Billing] Netflix 68.00 CNY');
    expect(daily.first.notes, contains('Manual renewal'));
    expect(daily.first.notes, contains('家庭账号'));
  });

  test('paused, one-time, and notify-off subscriptions stay quiet', () {
    final events = SystemCalendarEvents.build(
      [
        sub(id: 'paused', status: 'paused', nextBillingDate: today),
        sub(id: 'once', subscriptionType: 'one_time', nextBillingDate: today),
        sub(
          id: 'silent',
          nextBillingDate: today,
          notifyEnabled: false,
          remindDays: const [0],
        ),
      ],
      now: today,
      chinese: true,
    );
    expect(events.map((event) => event.token.split('/').first).toSet(), {
      'silent',
    });
    expect(events.first.alarmDaysBefore, isEmpty);
  });

  test(
    'shared price in the title is the payer share, notes keep the total',
    () {
      final events = SystemCalendarEvents.build(
        [
          sub(
            nextBillingDate: today,
            price: 100,
            myShareAmount: 25,
            isShared: true,
            totalSeats: 4,
            mySeats: 1,
          ),
        ],
        now: today,
        chinese: true,
      );
      expect(events.first.title, contains('25.00 CNY'));
      expect(events.first.notes, contains('AA 分摊 (1/4席, 总价 100.00 CNY)'));
    },
  );

  test(
    'tiered membership writes expiry events and skips the billing cycle',
    () {
      final events = SystemCalendarEvents.build(
        [
          sub(
            nextBillingDate: today,
            tiers: [
              SubscriptionTier(name: 'Old', expiresAt: DateTime(2020, 1, 1)),
              SubscriptionTier(
                name: 'SVIP',
                expiresAt: DateTime(2027, 6, 1),
                notifyEnabled: false,
              ),
              SubscriptionTier(name: 'VIP', expiresAt: DateTime(2028, 6, 1)),
            ],
          ),
        ],
        now: today,
        chinese: true,
      );

      expect(events.map((event) => event.token), [
        'sub-1/tier/1/20270601',
        'sub-1/tier/2/20280601',
      ]);
      expect(events[0].title, contains('将降级为 VIP'));
      expect(events[0].alarmDaysBefore, isEmpty);
      expect(events[1].title, contains('全部权益结束'));
      expect(events[1].alarmDaysBefore, [1, 3]);
      expect(events.any((event) => event.token.contains('/bill/')), isFalse);
    },
  );

  test('trial end is included inside the one-year window', () {
    final events = SystemCalendarEvents.build(
      [
        sub(
          trialEndDate: DateTime(2027, 1, 15),
          nextBillingDate: DateTime(2027, 1, 15),
        ),
      ],
      now: today,
      chinese: true,
    );
    expect(
      events.map((event) => event.token),
      contains('sub-1/trial/20270115'),
    );
    expect(
      events.firstWhere((event) => event.token.contains('/trial/')).title,
      contains('[试用期结束]'),
    );
  });

  test('missing remind days fall back to 1 and 3', () {
    expect(SystemCalendarEvents.parseRemindDays(null), [1, 3]);
    expect(SystemCalendarEvents.parseRemindDays('nope'), [1, 3]);
    expect(SystemCalendarEvents.parseRemindDays('[7]'), [7]);
  });
}
