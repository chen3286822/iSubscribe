import 'dart:convert';

import '../domain/billing_calculator.dart';
import '../domain/tier_calculator.dart';

/// One subscription plus the fields the billing snapshot does not carry.
class CalendarSyncSubscription {
  const CalendarSyncSubscription({
    required this.snapshot,
    required this.notifyEnabled,
    required this.remindDays,
    this.notes,
  });

  final SubscriptionSnapshot snapshot;
  final bool notifyEnabled;
  final List<int> remindDays;
  final String? notes;
}

/// One all-day event to write into the dedicated iCloud calendar.
class SystemCalendarEvent {
  const SystemCalendarEvent({
    required this.token,
    required this.title,
    required this.notes,
    required this.day,
    required this.alarmDaysBefore,
  });

  /// Stable identity. The native side stores this on the event so later
  /// syncs update the same row instead of adding another.
  final String token;
  final String title;
  final String notes;
  final DateTime day;
  final List<int> alarmDaysBefore;

  Map<String, dynamic> toMap() => {
    'token': token,
    'title': title,
    'notes': notes,
    'day': SystemCalendarEvents.formatDay(day),
    'alarmDaysBefore': alarmDaysBefore,
  };
}

/// Same window as the NAS `.ics` feed: 12 months of bills, 3 years of tiers.
class SystemCalendarEvents {
  const SystemCalendarEvents._();

  static List<int> parseRemindDays(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [1, 3];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) return const [1, 3];
      return decoded.map((item) => (item as num).toInt()).toList();
    } catch (_) {
      return const [1, 3];
    }
  }

  static List<SystemCalendarEvent> build(
    List<CalendarSyncSubscription> subs, {
    required DateTime now,
    required bool chinese,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final billHorizon = DateTime(today.year + 1, today.month, today.day);
    final tierHorizon = DateTime(today.year + 3, today.month, today.day);
    final events = <SystemCalendarEvent>[];

    for (final item in subs) {
      final sub = item.snapshot;
      if (sub.status != 'active') continue;
      final alarms = _alarms(item.notifyEnabled, item.remindDays);

      if (sub.trialEndDate != null &&
          _inRange(sub.trialEndDate!, today, billHorizon)) {
        final amount = BillingCalculator.effectiveRenewalAmount(sub);
        events.add(
          SystemCalendarEvent(
            token: '${sub.id}/trial/${_stamp(sub.trialEndDate!)}',
            title: chinese
                ? '[试用期结束] ${sub.name} (${_money(amount)} ${sub.currency})'
                : '[Trial ends] ${sub.name} (${_money(amount)} ${sub.currency})',
            notes: _join([
              chinese
                  ? '试用期结束提醒 · 续费方式: ${_renewalLabel(sub.renewalMode, chinese: chinese)}'
                  : 'Trial ends · Renewal: ${_renewalLabel(sub.renewalMode, chinese: chinese)}',
              _cleanNotes(item.notes),
            ]),
            day: _dateOnly(sub.trialEndDate!),
            alarmDaysBefore: alarms,
          ),
        );
      }

      if (sub.tiers.isNotEmpty) {
        final resolution = TierCalculator.resolve(sub.tiers, asOf: today);
        for (final entry in resolution.entries) {
          if (entry.state != TierState.active &&
              entry.state != TierState.queued) {
            continue;
          }
          final day = entry.tier.expiresAt;
          if (!_inRange(day, today, tierHorizon)) continue;
          final nextTier = resolution.nextTierAfter(entry.index)?.tier.name;
          final tierAlarms = _alarms(
            item.notifyEnabled && entry.tier.notifyEnabled,
            item.remindDays,
          );
          final String title;
          final String detail;
          if (nextTier != null) {
            title = chinese
                ? '[降级提醒] ${sub.name} ${entry.tier.name} 到期（将降级为 $nextTier）'
                : '[Downgrade] ${sub.name} ${entry.tier.name} ends (moves to $nextTier)';
            detail = chinese
                ? '${entry.tier.name} 到期后自动接力为 $nextTier'
                : '${entry.tier.name} then continues as $nextTier';
          } else {
            title = chinese
                ? '[会员到期] ${sub.name} ${entry.tier.name} 到期（全部权益结束）'
                : '[Membership ends] ${sub.name} ${entry.tier.name} ends';
            detail = chinese
                ? '${entry.tier.name} 到期后全部会员权益结束'
                : '${entry.tier.name} ends and the membership stops';
          }
          events.add(
            SystemCalendarEvent(
              token: '${sub.id}/tier/${entry.index}/${_stamp(day)}',
              title: title,
              notes: _join([detail, _cleanNotes(item.notes)]),
              day: _dateOnly(day),
              alarmDaysBefore: tierAlarms,
            ),
          );
        }
        continue;
      }

      if (sub.subscriptionType == 'one_time' ||
          sub.billingCycleUnit == 'once' ||
          sub.nextBillingDate == null) {
        continue;
      }

      final amount = BillingCalculator.effectiveRenewalAmount(sub);
      var cursor = _dateOnly(sub.nextBillingDate!);
      for (var occ = 0; occ < 60 && !cursor.isAfter(billHorizon); occ++) {
        if (!cursor.isBefore(today)) {
          events.add(
            SystemCalendarEvent(
              token: '${sub.id}/bill/${_stamp(cursor)}',
              title: chinese
                  ? '[扣费] ${sub.name} ${_money(amount)} ${sub.currency}'
                  : '[Billing] ${sub.name} ${_money(amount)} ${sub.currency}',
              notes: _join([
                _billingDetail(sub, chinese: chinese),
                _cleanNotes(item.notes),
              ]),
              day: cursor,
              alarmDaysBefore: alarms,
            ),
          );
        }
        final next = BillingCalculator.advanceBillingDate(
          cursor,
          sub.billingCycleUnit,
          sub.billingCycleCount,
        );
        if (!next.isAfter(cursor)) break;
        cursor = _dateOnly(next);
      }
    }

    events.sort((a, b) {
      final byDay = a.day.compareTo(b.day);
      if (byDay != 0) return byDay;
      return a.token.compareTo(b.token);
    });
    return events;
  }

  static List<int> _alarms(bool notify, List<int> remindDays) {
    if (!notify) return const [];
    return remindDays.where((day) => day > 0).toList(growable: false);
  }

  static bool _inRange(DateTime day, DateTime start, DateTime end) {
    final date = _dateOnly(day);
    return !date.isBefore(start) && !date.isAfter(end);
  }

  static String _billingDetail(
    SubscriptionSnapshot sub, {
    required bool chinese,
  }) {
    final count = sub.billingCycleCount > 0 ? sub.billingCycleCount : 1;
    final unit = _unitLabel(sub.billingCycleUnit, count, chinese: chinese);
    final cycle = chinese ? '周期: 每 $count $unit' : 'Every $count $unit';
    final buffer = StringBuffer(
      '${_renewalLabel(sub.renewalMode, chinese: chinese)} | $cycle',
    );
    if (sub.isShared) {
      final seats = sub.totalSeats > 0 ? sub.totalSeats : 1;
      final mine = sub.mySeats > 0 ? sub.mySeats : 1;
      if (chinese) {
        buffer.write(
          ' | AA 分摊 ($mine/$seats席, 总价 ${_money(sub.price)} ${sub.currency})',
        );
      } else {
        buffer.write(
          ' | Split ($mine/$seats seats, total ${_money(sub.price)} ${sub.currency})',
        );
      }
    }
    return buffer.toString();
  }

  static String _renewalLabel(String mode, {required bool chinese}) {
    final manual = mode == 'manual';
    if (chinese) return manual ? '手动续费' : '自动续费';
    return manual ? 'Manual renewal' : 'Auto-renew';
  }

  static String _unitLabel(String unit, int count, {required bool chinese}) {
    if (chinese) {
      switch (unit) {
        case 'day':
          return '天';
        case 'week':
          return '周';
        case 'year':
          return '年';
        default:
          return '月';
      }
    }
    final plural = count != 1;
    switch (unit) {
      case 'day':
        return plural ? 'days' : 'day';
      case 'week':
        return plural ? 'weeks' : 'week';
      case 'year':
        return plural ? 'years' : 'year';
      default:
        return plural ? 'months' : 'month';
    }
  }

  static String? _cleanNotes(String? notes) {
    final trimmed = notes?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _join(List<String?> parts) {
    return parts
        .whereType<String>()
        .where((part) => part.isNotEmpty)
        .join(' | ');
  }

  static String _money(double amount) => amount.toStringAsFixed(2);

  static DateTime _dateOnly(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  static String _stamp(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return '${day.year}$month$date';
  }

  static String formatDay(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$date';
  }
}
