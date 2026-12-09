import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:icloud_calendar/icloud_calendar.dart';

import 'system_calendar_events.dart';

class IcloudCalendarWriteResult {
  const IcloudCalendarWriteResult.ok() : ok = true, code = null;

  const IcloudCalendarWriteResult.fail(this.code) : ok = false;

  final bool ok;
  final String? code;
}

class StoredIcloudEvent {
  const StoredIcloudEvent({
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

class IcloudCalendarRead {
  const IcloudCalendarRead.ok(this.events) : code = null;

  const IcloudCalendarRead.fail(this.code) : events = const [];

  final List<StoredIcloudEvent> events;
  final String? code;

  bool get ok => code == null;
}

/// Talks to EventKit. On Windows and tests the channel is absent, so callers
/// get `unsupported` instead of throwing.
class IcloudCalendarGateway {
  const IcloudCalendarGateway._();

  static const calendarTitle = 'iSubscribe';

  static bool get isApple {
    if (kIsWeb) return false;
    return Platform.isIOS || Platform.isMacOS;
  }

  static Future<IcloudCalendarWriteResult> replace(
    List<SystemCalendarEvent> events,
  ) {
    return _invoke(
      () => IcloudCalendarWriter.replaceEvents(
        calendarTitle: calendarTitle,
        events: events.map((event) => event.toMap()).toList(),
      ),
    );
  }

  static Future<IcloudCalendarWriteResult> remove() {
    return _invoke(
      () => IcloudCalendarWriter.removeCalendar(calendarTitle: calendarTitle),
    );
  }

  static Future<IcloudCalendarRead> read() async {
    if (!isApple) {
      return const IcloudCalendarRead.fail('unsupported');
    }
    try {
      final raw = await IcloudCalendarWriter.readEvents(
        calendarTitle: calendarTitle,
      );
      if (raw['ok'] != true) {
        final code = raw['code'];
        return IcloudCalendarRead.fail(
          code is String && code.isNotEmpty ? code : 'failed',
        );
      }
      final rows = raw['events'];
      final events = <StoredIcloudEvent>[];
      if (rows is List) {
        for (final row in rows) {
          if (row is! Map) continue;
          events.add(
            StoredIcloudEvent(
              token: '${row['token'] ?? ''}',
              title: '${row['title'] ?? ''}',
              notes: '${row['notes'] ?? ''}',
              day: '${row['day'] ?? ''}',
            ),
          );
        }
      }
      return IcloudCalendarRead.ok(events);
    } on MissingPluginException {
      return const IcloudCalendarRead.fail('unsupported');
    } on PlatformException catch (error) {
      final code = error.code.trim();
      return IcloudCalendarRead.fail(code.isEmpty ? 'failed' : code);
    } catch (_) {
      return const IcloudCalendarRead.fail('failed');
    }
  }

  static Future<IcloudCalendarWriteResult> _invoke(
    Future<Map<String, dynamic>> Function() call,
  ) async {
    if (!isApple) {
      return const IcloudCalendarWriteResult.fail('unsupported');
    }
    try {
      final raw = await call();
      final ok = raw['ok'] == true;
      if (ok) return const IcloudCalendarWriteResult.ok();
      final code = raw['code'];
      if (code is String && code.isNotEmpty) {
        return IcloudCalendarWriteResult.fail(code);
      }
      return const IcloudCalendarWriteResult.fail('failed');
    } on MissingPluginException {
      return const IcloudCalendarWriteResult.fail('unsupported');
    } on PlatformException catch (error) {
      final code = error.code.trim();
      return IcloudCalendarWriteResult.fail(code.isEmpty ? 'failed' : code);
    } catch (_) {
      return const IcloudCalendarWriteResult.fail('failed');
    }
  }
}
