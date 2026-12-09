import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../sync/sync_controller.dart';
import '../database/app_database.dart';
import '../notifications/notification_service.dart';
import '../providers/app_providers.dart';
import 'calendar_event_restore.dart';
import 'icloud_calendar_gateway.dart';
import 'system_calendar_events.dart';

class IcloudCalendarState {
  const IcloudCalendarState({
    required this.enabled,
    required this.busy,
    required this.loaded,
    this.lastSyncedAtMs,
    this.errorCode,
  });

  final bool enabled;
  final bool busy;
  final bool loaded;
  final int? lastSyncedAtMs;
  final String? errorCode;

  IcloudCalendarState copyWith({
    bool? enabled,
    bool? busy,
    bool? loaded,
    int? lastSyncedAtMs,
    String? errorCode,
    bool clearError = false,
    bool clearSyncedAt = false,
  }) {
    return IcloudCalendarState(
      enabled: enabled ?? this.enabled,
      busy: busy ?? this.busy,
      loaded: loaded ?? this.loaded,
      lastSyncedAtMs: clearSyncedAt
          ? null
          : (lastSyncedAtMs ?? this.lastSyncedAtMs),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }
}

class IcloudCalendarController extends Notifier<IcloudCalendarState> {
  static const _enabledKey = 'icloud_calendar_enabled';
  static const _syncedKey = 'icloud_calendar_synced_at_ms';

  bool _ready = false;
  int _loadGen = 0;
  int _depth = 0;
  Future<void> _chain = Future<void>.value();
  Timer? _debounce;

  @override
  IcloudCalendarState build() {
    ref.onDispose(() => _debounce?.cancel());
    ref.listen(subscriptionsStreamProvider, (_, _) => _scheduleSync());
    ref.listen(localeProvider, (_, _) => _scheduleSync());
    _load();
    return const IcloudCalendarState(
      enabled: false,
      busy: false,
      loaded: false,
    );
  }

  Future<String?> enable() {
    return _enqueue(() async {
      final code = await _write();
      if (!ref.mounted) return code;
      final prefs = await SharedPreferences.getInstance();
      if (code != null) {
        await IcloudCalendarGateway.remove();
        await prefs.setBool(_enabledKey, false);
        if (!ref.mounted) return code;
        state = state.copyWith(
          enabled: false,
          errorCode: code,
          clearSyncedAt: true,
        );
        return code;
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await prefs.setBool(_enabledKey, true);
      await prefs.setInt(_syncedKey, now);
      if (!ref.mounted) return null;
      state = state.copyWith(
        enabled: true,
        clearError: true,
        lastSyncedAtMs: now,
      );
      return null;
    });
  }

  Future<String?> disable() {
    return _enqueue(() async {
      final result = await IcloudCalendarGateway.remove();
      if (!ref.mounted) return result.code;
      final prefs = await SharedPreferences.getInstance();
      if (!result.ok) {
        state = state.copyWith(enabled: true, errorCode: result.code);
        return result.code;
      }
      await prefs.setBool(_enabledKey, false);
      await prefs.remove(_syncedKey);
      if (!ref.mounted) return null;
      state = state.copyWith(
        enabled: false,
        clearError: true,
        clearSyncedAt: true,
      );
      return null;
    });
  }

  Future<void> syncIfEnabled() {
    if (!_ready || !state.enabled) return Future<void>.value();
    return _enqueue(() async {
      if (!ref.mounted || !state.enabled) return;
      final code = await _write();
      if (!ref.mounted || !state.enabled) return;
      final prefs = await SharedPreferences.getInstance();
      if (code != null) {
        state = state.copyWith(errorCode: code);
        return;
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt(_syncedKey, now);
      if (!ref.mounted) return;
      state = state.copyWith(clearError: true, lastSyncedAtMs: now);
    });
  }

  Future<void> _load() async {
    final gen = ++_loadGen;
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted || gen != _loadGen) return;
    _ready = true;
    final enabled = prefs.getBool(_enabledKey) ?? false;
    state = IcloudCalendarState(
      enabled: enabled,
      busy: false,
      loaded: true,
      lastSyncedAtMs: prefs.getInt(_syncedKey),
    );
    if (enabled) {
      await syncIfEnabled();
    }
  }

  void _scheduleSync() {
    _debounce?.cancel();
    if (!_ready || !state.enabled) return;
    _debounce = Timer(const Duration(milliseconds: 800), () {
      if (!ref.mounted) return;
      syncIfEnabled();
    });
  }

  Future<String?> _write() async {
    try {
      final db = ref.read(appDatabaseProvider);
      var subs = await db.getAllNonDeletedSubscriptions();
      if (subs.isEmpty) {
        final restored = await _restoreFromCalendar(db);
        if (restored == null) return 'failed';
        if (!ref.mounted) return 'failed';
        subs = await db.getAllNonDeletedSubscriptions();
      }
      if (!ref.mounted) return 'failed';
      final chinese = ref.read(localeProvider).languageCode.startsWith('zh');
      final events = SystemCalendarEvents.build(
        [
          for (final sub in subs)
            CalendarSyncSubscription(
              snapshot: AppDatabase.toSubscriptionSnapshot(sub),
              notifyEnabled: sub.notifyEnabled,
              remindDays: SystemCalendarEvents.parseRemindDays(
                sub.remindDaysBefore,
              ),
              notes: sub.notes,
            ),
        ],
        now: DateTime.now(),
        chinese: chinese,
      );
      if (events.isEmpty) {
        return null;
      }
      final result = await IcloudCalendarGateway.replace(events);
      if (!result.ok) {
        debugPrint('iCloud calendar write failed: ${result.code}');
      }
      return result.ok ? null : result.code;
    } catch (error) {
      debugPrint('iCloud calendar write failed: $error');
      return 'failed';
    }
  }

  /// Recreates subscriptions from billing events already in iCloud.
  /// Returns null when the calendar could not be read.
  Future<int?> _restoreFromCalendar(AppDatabase db) async {
    final read = await IcloudCalendarGateway.read();
    if (!read.ok) return null;
    final drafts = CalendarEventRestore.restore([
      for (final event in read.events)
        StoredCalendarEvent(
          token: event.token,
          title: event.title,
          notes: event.notes,
          day: event.day,
        ),
    ], now: DateTime.now());
    if (drafts.isEmpty) return 0;
    final existing = await db.getAllSubscriptionsIncludingDeleted();
    final known = existing.map((sub) => sub.id).toSet();
    final now = DateTime.now().millisecondsSinceEpoch;
    var inserted = 0;
    for (final draft in drafts) {
      if (known.contains(draft.id)) continue;
      await db.upsertSubscription(
        SubscriptionsCompanion.insert(
          id: draft.id,
          name: draft.name,
          price: draft.price,
          currency: Value(draft.currency),
          billingCycleUnit: Value(draft.billingCycleUnit),
          billingCycleCount: Value(draft.billingCycleCount),
          renewalMode: Value(draft.renewalMode),
          startDate: AppDatabase.formatDate(draft.startDate),
          nextBillingDate: Value(AppDatabase.formatDate(draft.nextBillingDate)),
          createdAtMs: now,
          updatedAtMs: 1,
          isDirty: const Value(false),
        ),
      );
      inserted++;
    }
    if (inserted > 0) {
      final subs = await db.getAllNonDeletedSubscriptions();
      await NotificationService.instance.rescheduleAll(subs);
    }
    return inserted;
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    _depth++;
    if (!state.busy) {
      state = state.copyWith(busy: true);
    }
    final completer = Completer<T>();
    _chain = _chain.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      } finally {
        _depth--;
        if (_depth == 0 && ref.mounted && state.busy) {
          state = state.copyWith(busy: false);
        }
      }
    });
    return completer.future;
  }
}

final icloudCalendarProvider =
    NotifierProvider<IcloudCalendarController, IcloudCalendarState>(
      IcloudCalendarController.new,
    );
