import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../domain/billing_calculator.dart';
import '../domain/currency_converter.dart';

class WidgetUpcomingItem {
  const WidgetUpcomingItem({
    required this.name,
    required this.brandColor,
    required this.formattedAmount,
    required this.dueDate,
    required this.daysUntilDue,
    required this.isTrial,
  });

  final String name;
  final String brandColor;
  final String formattedAmount;
  final String dueDate;
  final int daysUntilDue;
  final bool isTrial;

  Map<String, dynamic> toJson() => {
        'name': name,
        'brand_color': brandColor,
        'formatted_amount': formattedAmount,
        'due_date': dueDate,
        'days_until_due': daysUntilDue,
        'is_trial': isTrial,
      };
}

class WidgetSnapshot {
  const WidgetSnapshot({
    required this.baseCurrency,
    required this.currencySymbol,
    required this.monthlyRemainingAmount,
    required this.monthlyTotalAmount,
    required this.activeCount,
    required this.updatedAtMs,
    required this.upcomingItems,
  });

  final String baseCurrency;
  final String currencySymbol;
  final double monthlyRemainingAmount;
  final double monthlyTotalAmount;
  final int activeCount;
  final int updatedAtMs;
  final List<WidgetUpcomingItem> upcomingItems;

  Map<String, dynamic> toJson() => {
        'base_currency': baseCurrency,
        'currency_symbol': currencySymbol,
        'monthly_remaining_amount': monthlyRemainingAmount,
        'monthly_total_amount': monthlyTotalAmount,
        'active_count': activeCount,
        'updated_at_ms': updatedAtMs,
        'upcoming_items': upcomingItems.map((e) => e.toJson()).toList(),
      };

  String toJsonString() => jsonEncode(toJson());
}

class WidgetSnapshotService {
  const WidgetSnapshotService._();

  static const String prefsKey = 'latest_widget_snapshot_json';
  static const MethodChannel _channel = MethodChannel('com.isubscribe/widget');

  /// Pure computation function for monthly remaining billings, monthly total, and top 3 upcoming renewals.
  static WidgetSnapshot computeSnapshot(
    List<Subscription> subs,
    CurrencyConverter converter, {
    DateTime? now,
    bool useMyShare = true,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final monthEnd = DateTime(today.year, today.month + 1, 0);
    final horizon = today.add(const Duration(days: 90));

    final activeSnaps = subs
        .where((s) => s.deletedAtMs == null && s.status == 'active')
        .map(AppDatabase.toSubscriptionSnapshot)
        .toList();

    final monthlyTotal = activeSnaps.fold<double>(
      0.0,
      (sum, s) =>
          sum +
          BillingCalculator.monthlyEquivalentInBase(
            s,
            converter,
            useMyShare: useMyShare,
          ),
    );

    final monthEvents = BillingCalculator.projectEventsInRange(
      activeSnaps,
      converter,
      from: today,
      to: monthEnd,
      useMyShare: useMyShare,
    );
    final remainingThisMonth = monthEvents
        .where((e) => !e.isTrialEnd && e.countsTowardsBillingTotal)
        .fold<double>(0.0, (sum, e) => sum + e.amountInBase);

    final upcomingEvents = BillingCalculator.projectEventsInRange(
      activeSnaps,
      converter,
      from: today,
      to: horizon,
      useMyShare: useMyShare,
    );

    final seenKeys = <String>{};
    final upcomingItems = <WidgetUpcomingItem>[];
    for (final ev in upcomingEvents) {
      final dateStr = AppDatabase.formatDate(ev.date);
      final dedupeKey = '${ev.subscription.id}:${ev.tierName ?? ''}:$dateStr';
      if (!seenKeys.add(dedupeKey)) continue;
      final sym = CurrencyConverter.symbolFor(ev.subscription.currency);
      final displayName = ev.tierName != null
          ? '${ev.subscription.name} · ${ev.tierName}'
          : ev.subscription.name;
      final formattedAmount = (!ev.countsTowardsBillingTotal && ev.tierName != null)
          ? (ev.nextTierName != null ? '→ ${ev.nextTierName}' : '—')
          : '$sym${ev.amountInOriginal.toStringAsFixed(2)}';
      upcomingItems.add(
        WidgetUpcomingItem(
          name: displayName,
          brandColor: ev.subscription.brandColor,
          formattedAmount: formattedAmount,
          dueDate: dateStr,
          daysUntilDue: ev.date.difference(today).inDays,
          isTrial: ev.isTrialEnd,
        ),
      );
      if (upcomingItems.length >= 3) break;
    }

    return WidgetSnapshot(
      baseCurrency: converter.baseCurrency,
      currencySymbol: CurrencyConverter.symbolFor(converter.baseCurrency),
      monthlyRemainingAmount: remainingThisMonth,
      monthlyTotalAmount: monthlyTotal,
      activeCount: activeSnaps.length,
      updatedAtMs: refNow.millisecondsSinceEpoch,
      upcomingItems: upcomingItems,
    );
  }

  /// Computes snapshot from [db], persists locally, and pushes to the iOS WidgetKit extension when on iOS.
  static Future<WidgetSnapshot> syncFromDatabase(AppDatabase db) async {
    final converter = await db.buildCurrencyConverter();
    final subs = await db.getAllNonDeletedSubscriptions();
    final snapshot = computeSnapshot(subs, converter);
    final jsonStr = snapshot.toJsonString();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, jsonStr);
    } catch (_) {}

    try {
      if (Platform.isIOS) {
        await _channel.invokeMethod<void>('updateSnapshot', jsonStr);
      }
    } catch (_) {}

    return snapshot;
  }
}
