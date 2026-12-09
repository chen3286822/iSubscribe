import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/calendar/calendar_event_restore.dart';

void main() {
  const id = '88a3cd5e-0792-4fa9-8754-abd8c0f50d0e';

  test('restores one subscription from several monthly billing events', () {
    final restored = CalendarEventRestore.restore([
      StoredCalendarEvent(
        token: '$id/bill/20270111',
        title: '[扣费] iCloud+ 200GB 21.00 CNY',
        notes: '自动续费 | 周期: 每 1 月',
        day: '2027-01-11',
      ),
      StoredCalendarEvent(
        token: '$id/bill/20261211',
        title: '[扣费] iCloud+ 200GB 21.00 CNY',
        notes: '自动续费 | 周期: 每 1 月\nisubscribe:$id/bill/20261211',
        day: '2026-12-11',
      ),
      StoredCalendarEvent(
        token: '$id/trial/20261201',
        title: '[试用期结束] iCloud+ 200GB (21.00 CNY)',
        notes: '',
        day: '2026-12-01',
      ),
    ], now: DateTime(2026, 12, 9));

    expect(restored, hasLength(1));
    final sub = restored.single;
    expect(sub.id, id);
    expect(sub.name, 'iCloud+ 200GB');
    expect(sub.price, 21);
    expect(sub.currency, 'CNY');
    expect(sub.billingCycleUnit, 'month');
    expect(sub.billingCycleCount, 1);
    expect(sub.renewalMode, 'auto');
    expect(sub.startDate, DateTime(2026, 12, 11));
    expect(sub.nextBillingDate, DateTime(2026, 12, 11));
  });

  test('uses the latest past date when every bill is already due', () {
    final restored = CalendarEventRestore.restore([
      StoredCalendarEvent(
        token: '$id/bill/20261111',
        title: '[Billing] Netflix 15.99 USD',
        notes: 'Manual renewal | Every 1 month',
        day: '2026-11-11',
      ),
    ], now: DateTime(2026, 12, 9));

    expect(restored.single.nextBillingDate, DateTime(2026, 11, 11));
    expect(restored.single.renewalMode, 'manual');
    expect(restored.single.currency, 'USD');
  });
}
