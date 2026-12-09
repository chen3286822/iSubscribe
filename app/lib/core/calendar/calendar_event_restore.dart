/// A billing row already stored in the iSubscribe calendar.
class StoredCalendarEvent {
  const StoredCalendarEvent({
    required this.token,
    required this.title,
    required this.notes,
    required this.day,
  });

  final String token;
  final String title;
  final String notes;
  final String day;
}

/// Enough of a subscription to recreate it from calendar events.
class RestoredSubscription {
  const RestoredSubscription({
    required this.id,
    required this.name,
    required this.price,
    required this.currency,
    required this.billingCycleUnit,
    required this.billingCycleCount,
    required this.renewalMode,
    required this.startDate,
    required this.nextBillingDate,
  });

  final String id;
  final String name;
  final double price;
  final String currency;
  final String billingCycleUnit;
  final int billingCycleCount;
  final String renewalMode;
  final DateTime startDate;
  final DateTime nextBillingDate;
}

/// Rebuilds subscriptions from `[扣费]` events written by this app.
class CalendarEventRestore {
  const CalendarEventRestore._();

  static final _token = RegExp(
    r'^([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})/bill/(\d{8})$',
  );
  static final _title = RegExp(
    r'^\[(?:扣费|Billing)\]\s+(.+)\s+(\d+(?:\.\d+)?)\s+([A-Z]{3})$',
  );
  static final _cycleZh = RegExp(r'每\s+(\d+)\s+(天|周|月|年)');
  static final _cycleEn = RegExp(
    r'Every\s+(\d+)\s+(day|days|week|weeks|month|months|year|years)',
    caseSensitive: false,
  );

  static List<RestoredSubscription> restore(
    List<StoredCalendarEvent> events, {
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final grouped = <String, List<_Bill>>{};
    for (final event in events) {
      final bill = _parse(event);
      if (bill == null) continue;
      grouped.putIfAbsent(bill.id, () => []).add(bill);
    }

    final restored = <RestoredSubscription>[];
    for (final bills in grouped.values) {
      bills.sort((a, b) => a.day.compareTo(b.day));
      final named = bills.where((bill) => bill.name.isNotEmpty);
      final sample = named.isEmpty ? bills.last : named.last;
      var next = bills.last;
      for (final bill in bills) {
        if (!bill.day.isBefore(today)) {
          next = bill;
          break;
        }
      }
      restored.add(
        RestoredSubscription(
          id: sample.id,
          name: sample.name,
          price: sample.price,
          currency: sample.currency,
          billingCycleUnit: sample.cycleUnit,
          billingCycleCount: sample.cycleCount,
          renewalMode: sample.renewalMode,
          startDate: bills.first.day,
          nextBillingDate: next.day,
        ),
      );
    }
    restored.sort((a, b) => a.name.compareTo(b.name));
    return restored;
  }

  static _Bill? _parse(StoredCalendarEvent event) {
    final token = _token.firstMatch(event.token.trim());
    if (token == null) return null;
    final day = _parseDay(token.group(2)!);
    final fromField = _parseDay(event.day);
    if (day == null && fromField == null) return null;
    final title = _title.firstMatch(event.title.trim());
    final name = title?.group(1)?.trim() ?? '';
    final price = double.tryParse(title?.group(2) ?? '') ?? 0;
    final currency = title?.group(3) ?? 'CNY';
    final cycle = _parseCycle(event.notes);
    return _Bill(
      id: token.group(1)!,
      name: name,
      price: price,
      currency: currency,
      day: day ?? fromField!,
      cycleUnit: cycle.$1,
      cycleCount: cycle.$2,
      renewalMode:
          event.notes.contains('手动续费') ||
              event.notes.toLowerCase().contains('manual')
          ? 'manual'
          : 'auto',
    );
  }

  static (String, int) _parseCycle(String notes) {
    final zh = _cycleZh.firstMatch(notes);
    if (zh != null) {
      return (_unitZh(zh.group(2)!), int.parse(zh.group(1)!));
    }
    final en = _cycleEn.firstMatch(notes);
    if (en != null) {
      return (_unitEn(en.group(2)!), int.parse(en.group(1)!));
    }
    return ('month', 1);
  }

  static String _unitZh(String unit) {
    switch (unit) {
      case '天':
        return 'day';
      case '周':
        return 'week';
      case '年':
        return 'year';
      default:
        return 'month';
    }
  }

  static String _unitEn(String unit) {
    switch (unit.toLowerCase()) {
      case 'day':
      case 'days':
        return 'day';
      case 'week':
      case 'weeks':
        return 'week';
      case 'year':
      case 'years':
        return 'year';
      default:
        return 'month';
    }
  }

  static DateTime? _parseDay(String raw) {
    final text = raw.trim();
    final compact = RegExp(r'^(\d{4})(\d{2})(\d{2})$').firstMatch(text);
    final dashed = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    final match = compact ?? dashed;
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }
}

class _Bill {
  const _Bill({
    required this.id,
    required this.name,
    required this.price,
    required this.currency,
    required this.day,
    required this.cycleUnit,
    required this.cycleCount,
    required this.renewalMode,
  });

  final String id;
  final String name;
  final double price;
  final String currency;
  final DateTime day;
  final String cycleUnit;
  final int cycleCount;
  final String renewalMode;
}
