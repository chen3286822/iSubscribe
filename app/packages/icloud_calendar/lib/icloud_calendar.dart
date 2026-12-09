import 'package:flutter/services.dart';

/// EventKit bridge. Creates and deletes one iCloud calendar owned by the app.
class IcloudCalendarWriter {
  static const channelName = 'com.isubscribe/icloud_calendar';
  static const _channel = MethodChannel(channelName);

  static Future<Map<String, dynamic>> replaceEvents({
    required String calendarTitle,
    required List<Map<String, dynamic>> events,
  }) async {
    final raw = await _channel.invokeMethod<dynamic>('replaceEvents', {
      'calendarTitle': calendarTitle,
      'events': events,
    });
    return _asMap(raw);
  }

  static Future<Map<String, dynamic>> readEvents({
    required String calendarTitle,
  }) async {
    final raw = await _channel.invokeMethod<dynamic>('readEvents', {
      'calendarTitle': calendarTitle,
    });
    return _asMap(raw);
  }

  static Future<Map<String, dynamic>> removeCalendar({
    required String calendarTitle,
  }) async {
    final raw = await _channel.invokeMethod<dynamic>('removeCalendar', {
      'calendarTitle': calendarTitle,
    });
    return _asMap(raw);
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return const {'ok': false, 'code': 'failed'};
  }
}
