import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import '../domain/billing_calculator.dart';
import '../domain/currency_converter.dart';
import '../domain/tier_calculator.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'iSubscribe',
        appUserModelId: 'com.isubscribe.app',
        guid: 'b4c36ab7-38bd-46f4-9a7d-333f477e7dc2',
      );
      const initSettings = InitializationSettings(
        iOS: darwinSettings,
        macOS: darwinSettings,
        windows: windowsSettings,
      );
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {
      // Gracefully degrade on test runners or headless environments.
    }
  }

  Future<void> rescheduleAll(List<Subscription> subs) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
      final now = DateTime.now();
      var notifId = 100;

      for (final sub in subs) {
        if (sub.deletedAtMs != null ||
            sub.status != 'active' ||
            !sub.notifyEnabled) {
          continue;
        }
        final remindDays = _parseRemindDays(sub.remindDaysBefore);
        final snap = AppDatabase.toSubscriptionSnapshot(sub);
        final effective = BillingCalculator.effectiveAmount(snap, useMyShare: true);
        final sym = CurrencyConverter.symbolFor(sub.currency);

        if (snap.tiers.isNotEmpty) {
          if (sub.trialEndDate != null) {
            final trialDate = AppDatabase.parseDate(sub.trialEndDate);
            if (trialDate != null) {
              for (final daysBefore in remindDays) {
                final fireDate = DateTime(
                  trialDate.year,
                  trialDate.month,
                  trialDate.day - daysBefore,
                  9,
                  0,
                );
                if (!fireDate.isAfter(now)) continue;
                await _plugin.zonedSchedule(
                  id: notifId++,
                  title: '试用期即将结束：${sub.name}',
                  body:
                      '$daysBefore 天后到期（$sym${effective.toStringAsFixed(2)} ${sub.currency}）',
                  scheduledDate: tz.TZDateTime.from(fireDate, tz.local),
                  notificationDetails: const NotificationDetails(
                    iOS: DarwinNotificationDetails(),
                    macOS: DarwinNotificationDetails(),
                    windows: WindowsNotificationDetails(),
                  ),
                  androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                );
                if (notifId > 500) return;
              }
            }
          }

          final resolution = TierCalculator.resolve(snap.tiers, asOf: now);
          for (final entry in resolution.entries) {
            if ((entry.state != TierState.active &&
                    entry.state != TierState.queued) ||
                !entry.tier.notifyEnabled) {
              continue;
            }
            final targetDate = entry.tier.expiresAt;
            final nextTier = resolution.nextTierAfter(entry.index)?.tier.name;
            for (final daysBefore in remindDays) {
              final fireDate = DateTime(
                targetDate.year,
                targetDate.month,
                targetDate.day - daysBefore,
                9,
                0,
              );
              if (!fireDate.isAfter(now)) continue;
              final title = nextTier != null
                  ? '会员降级提醒：${sub.name} (${entry.tier.name})'
                  : '会员到期提醒：${sub.name} (${entry.tier.name})';
              final body = nextTier != null
                  ? '$daysBefore 天后到期，将降级为 $nextTier'
                  : '$daysBefore 天后全部权益到期';
              await _plugin.zonedSchedule(
                id: notifId++,
                title: title,
                body: body,
                scheduledDate: tz.TZDateTime.from(fireDate, tz.local),
                notificationDetails: const NotificationDetails(
                  iOS: DarwinNotificationDetails(),
                  macOS: DarwinNotificationDetails(),
                  windows: WindowsNotificationDetails(),
                ),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              );
              if (notifId > 500) return;
            }
          }
          continue;
        }

        final targetDate = sub.trialEndDate != null
            ? AppDatabase.parseDate(sub.trialEndDate)
            : AppDatabase.parseDate(sub.nextBillingDate);
        if (targetDate == null) continue;

        for (final daysBefore in remindDays) {
          final fireDate = DateTime(
            targetDate.year,
            targetDate.month,
            targetDate.day - daysBefore,
            9,
            0,
          );
          if (!fireDate.isAfter(now)) continue;
          final title = sub.trialEndDate != null
              ? '试用期即将结束：${sub.name}'
              : '订阅续费提醒：${sub.name}';
          final body =
              '$daysBefore 天后到期（$sym${effective.toStringAsFixed(2)} ${sub.currency}）';

          await _plugin.zonedSchedule(
            id: notifId++,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(fireDate, tz.local),
            notificationDetails: const NotificationDetails(
              iOS: DarwinNotificationDetails(),
              macOS: DarwinNotificationDetails(),
              windows: WindowsNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
          if (notifId > 500) return;
        }
      }
    } catch (_) {
      // Never block user flow if OS notification permissions are denied.
    }
  }

  static List<int> _parseRemindDays(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list.map((e) => (e as num).toInt()).where((e) => e >= 0).toList();
      return parsed.isEmpty ? [1, 3] : parsed;
    } catch (_) {
      return [1, 3];
    }
  }
}
