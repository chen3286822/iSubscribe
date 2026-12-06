import 'dart:math' as math;

import 'currency_converter.dart';
import 'tier_calculator.dart';

/// Pure Dart representation of a subscription for financial & schedule calculations.
class SubscriptionSnapshot {
  const SubscriptionSnapshot({
    required this.id,
    required this.name,
    required this.subscriptionType,
    required this.renewalMode,
    required this.status,
    required this.price,
    this.renewalPrice,
    this.voucherAmount,
    required this.currency,
    required this.billingCycleUnit,
    required this.billingCycleCount,
    required this.startDate,
    this.nextBillingDate,
    this.endDate,
    this.trialEndDate,
    this.trialPrice,
    this.isShared = false,
    this.totalSeats = 1,
    this.mySeats = 1,
    this.myShareAmount,
    this.categoryId,
    this.paymentMethodId,
    this.iconName = 'credit_card',
    this.iconUrl,
    this.url,
    this.brandColor = '#007AFF',
    this.tiers = const [],
  });

  final String id;
  final String name;
  final String subscriptionType; // recurring | trial | one_time
  final String renewalMode; // auto | manual
  final String status; // active | paused | cancelled | expired
  final double price;

  /// Optional next-renewal regular price when current period has an intro/promo price (e.g. Black Friday).
  final double? renewalPrice;

  /// Optional per-cycle voucher/credit deduction (e.g. monthly cloud credit).
  final double? voucherAmount;

  final String currency;
  final String billingCycleUnit; // day | week | month | year | once
  final int billingCycleCount;
  final DateTime startDate;
  final DateTime? nextBillingDate;
  final DateTime? endDate;
  final DateTime? trialEndDate;
  final double? trialPrice;
  final bool isShared;
  final int totalSeats;
  final int mySeats;
  final double? myShareAmount;
  final String? categoryId;
  final String? paymentMethodId;
  final String iconName;
  final String? iconUrl;
  final String? url;
  final String brandColor;
  final List<SubscriptionTier> tiers;
}

class BillingSnapshotDraft {
  const BillingSnapshotDraft({
    required this.subscriptionId,
    required this.billedDate,
    required this.amount,
    required this.myShareAmount,
    required this.currency,
    required this.rateToBase,
    this.paymentMethodId,
  });

  final String subscriptionId;
  final DateTime billedDate;
  final double amount;
  final double myShareAmount;
  final String currency;
  final double rateToBase;
  final String? paymentMethodId;
}

class ProjectedRenewalEvent {
  const ProjectedRenewalEvent({
    required this.subscription,
    required this.date,
    required this.isTrialEnd,
    required this.amountInOriginal,
    required this.amountInBase,
    this.tierName,
    this.nextTierName,
    this.countsTowardsBillingTotal = true,
  });

  final SubscriptionSnapshot subscription;
  final DateTime date;
  final bool isTrialEnd;
  final double amountInOriginal;
  final double amountInBase;
  final String? tierName;
  final String? nextTierName;
  final bool countsTowardsBillingTotal;
}

/// Pure Dart financial calculator: cycle normalization, AA split, voucher deduction,
/// promo renewal price projection, buyout amortization, date advancement, and billing snapshots.
class BillingCalculator {
  const BillingCalculator._();

  static const double daysPerMonth = 365.25 / 12.0;

  static double _applyShareAndVoucher(
    SubscriptionSnapshot sub,
    double grossBill, {
    required bool useMyShare,
  }) {
    if (!useMyShare) {
      return grossBill;
    }

    double myGross;
    if (!sub.isShared) {
      myGross = grossBill;
    } else if (sub.myShareAmount != null && grossBill == sub.price) {
      myGross = sub.myShareAmount!;
    } else {
      final total = sub.totalSeats > 0 ? sub.totalSeats : 1;
      final mine = sub.mySeats > 0 ? sub.mySeats : 1;
      myGross = grossBill * (mine / total);
    }

    final voucher = sub.voucherAmount ?? 0.0;
    if (voucher > 0) {
      return math.max(0.0, myGross - voucher);
    }
    return myGross;
  }

  /// Current-period effective amount in original currency (after AA share and voucher deduction when [useMyShare] is true).
  static double effectiveAmount(SubscriptionSnapshot sub, {bool useMyShare = true}) {
    return _applyShareAndVoucher(sub, sub.price, useMyShare: useMyShare);
  }

  /// Next-renewal effective amount in original currency (uses [renewalPrice] if set, otherwise [price]).
  static double effectiveRenewalAmount(
    SubscriptionSnapshot sub, {
    bool useMyShare = true,
  }) {
    final targetPrice = sub.renewalPrice ?? sub.price;
    return _applyShareAndVoucher(sub, targetPrice, useMyShare: useMyShare);
  }

  /// Normalizes a subscription's recurring cost into a monthly equivalent in original currency.
  /// Returns 0 for non-active or one-time buyout subscriptions.
  static double monthlyEquivalentOriginal(
    SubscriptionSnapshot sub, {
    bool useMyShare = true,
  }) {
    if (sub.status != 'active') return 0.0;
    if (sub.subscriptionType == 'one_time' || sub.billingCycleUnit == 'once') {
      return 0.0;
    }
    final baseAmount = effectiveAmount(sub, useMyShare: useMyShare);
    final count = sub.billingCycleCount > 0 ? sub.billingCycleCount : 1;
    switch (sub.billingCycleUnit) {
      case 'day':
        return (baseAmount / count) * daysPerMonth;
      case 'week':
        return (baseAmount / (count * 7.0)) * daysPerMonth;
      case 'month':
        return baseAmount / count;
      case 'year':
        return baseAmount / (12.0 * count);
      default:
        return 0.0;
    }
  }

  /// Monthly equivalent converted to base currency.
  static double monthlyEquivalentInBase(
    SubscriptionSnapshot sub,
    CurrencyConverter converter, {
    bool useMyShare = true,
  }) {
    final orig = monthlyEquivalentOriginal(sub, useMyShare: useMyShare);
    return converter.convertToBase(orig, sub.currency);
  }

  /// Annual equivalent converted to base currency.
  static double annualEquivalentInBase(
    SubscriptionSnapshot sub,
    CurrencyConverter converter, {
    bool useMyShare = true,
  }) {
    return monthlyEquivalentInBase(sub, converter, useMyShare: useMyShare) * 12.0;
  }

  /// Daily amortization for one-time buyout / multi-year fixed purchases.
  static double buyoutDailyAmortizationInBase(
    SubscriptionSnapshot sub,
    CurrencyConverter converter, {
    DateTime? asOf,
    bool useMyShare = true,
  }) {
    final effective = effectiveAmount(sub, useMyShare: useMyShare);
    final inBase = converter.convertToBase(effective, sub.currency);
    final start = DateTime(sub.startDate.year, sub.startDate.month, sub.startDate.day);
    final ref = asOf != null
        ? DateTime(asOf.year, asOf.month, asOf.day)
        : DateTime.now();

    final targetEnd = sub.endDate != null
        ? DateTime(sub.endDate!.year, sub.endDate!.month, sub.endDate!.day)
        : ref;
    final days = math.max(1, targetEnd.difference(start).inDays);
    return inBase / days;
  }

  /// Advances a billing date by `count` units with month-end clamping (e.g. Jan 31 + 1 month -> Feb 28/29).
  static DateTime advanceBillingDate(DateTime date, String unit, int count) {
    final step = count > 0 ? count : 1;
    switch (unit) {
      case 'day':
        return DateTime(date.year, date.month, date.day + step);
      case 'week':
        return DateTime(date.year, date.month, date.day + (7 * step));
      case 'month':
        return addMonthsClamped(date, step);
      case 'year':
        return addMonthsClamped(date, 12 * step);
      default:
        return date;
    }
  }

  static DateTime addMonthsClamped(DateTime date, int months) {
    final totalMonths = (date.year * 12) + (date.month - 1) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = math.min(date.day, lastDayOfTargetMonth);
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  /// Projects all billing & trial-end occurrences inside `[from, to]` inclusive.
  static List<ProjectedRenewalEvent> projectEventsInRange(
    List<SubscriptionSnapshot> subs,
    CurrencyConverter converter, {
    required DateTime from,
    required DateTime to,
    bool useMyShare = true,
  }) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    final events = <ProjectedRenewalEvent>[];

    for (final sub in subs) {
      if (sub.status != 'active') continue;

      if (sub.trialEndDate != null) {
        final tDate = DateTime(sub.trialEndDate!.year, sub.trialEndDate!.month, sub.trialEndDate!.day);
        if (!tDate.isBefore(start) && !tDate.isAfter(end)) {
          final amtOrig = effectiveRenewalAmount(sub, useMyShare: useMyShare);
          events.add(
            ProjectedRenewalEvent(
              subscription: sub,
              date: tDate,
              isTrialEnd: true,
              amountInOriginal: amtOrig,
              amountInBase: converter.convertToBase(amtOrig, sub.currency),
            ),
          );
        }
      }

      if (sub.tiers.isNotEmpty) {
        final resolution = TierCalculator.resolve(sub.tiers, asOf: start);
        for (final entry in resolution.entries) {
          if (entry.state != TierState.active &&
              entry.state != TierState.queued) {
            continue;
          }
          final d = entry.tier.expiresAt;
          if (!d.isBefore(start) && !d.isAfter(end)) {
            final isPrimary = entry == resolution.activeEntry;
            final nextTier = resolution.nextTierAfter(entry.index)?.tier.name;
            final isBillable = isPrimary && sub.subscriptionType != 'one_time';
            final amtOrig = isBillable
                ? effectiveRenewalAmount(sub, useMyShare: useMyShare)
                : 0.0;
            final amtBase = isBillable
                ? converter.convertToBase(amtOrig, sub.currency)
                : 0.0;
            events.add(
              ProjectedRenewalEvent(
                subscription: sub,
                date: d,
                isTrialEnd: false,
                amountInOriginal: amtOrig,
                amountInBase: amtBase,
                tierName: entry.tier.name,
                nextTierName: nextTier,
                countsTowardsBillingTotal: isBillable,
              ),
            );
          }
        }
        continue;
      }

      if (sub.subscriptionType == 'one_time' ||
          sub.billingCycleUnit == 'once' ||
          sub.nextBillingDate == null) {
        continue;
      }

      var cursor = DateTime(
        sub.nextBillingDate!.year,
        sub.nextBillingDate!.month,
        sub.nextBillingDate!.day,
      );
      final amtOrig = effectiveRenewalAmount(sub, useMyShare: useMyShare);
      final amtBase = converter.convertToBase(amtOrig, sub.currency);

      for (var i = 0; i < 120 && !cursor.isAfter(end); i++) {
        if (!cursor.isBefore(start)) {
          events.add(
            ProjectedRenewalEvent(
              subscription: sub,
              date: cursor,
              isTrialEnd: false,
              amountInOriginal: amtOrig,
              amountInBase: amtBase,
            ),
          );
        }
        final next = advanceBillingDate(cursor, sub.billingCycleUnit, sub.billingCycleCount);
        if (!next.isAfter(cursor)) break;
        cursor = next;
      }
    }

    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }

  /// Creates an immutable billing record snapshot preserving current amount & FX rate.
  static BillingSnapshotDraft createBillingSnapshot(
    SubscriptionSnapshot sub,
    CurrencyConverter converter, {
    DateTime? billedDate,
    bool useRenewalPrice = true,
  }) {
    final date = billedDate ?? sub.nextBillingDate ?? DateTime.now();
    final gross = useRenewalPrice ? (sub.renewalPrice ?? sub.price) : sub.price;
    final myActual = useRenewalPrice
        ? effectiveRenewalAmount(sub, useMyShare: true)
        : effectiveAmount(sub, useMyShare: true);

    return BillingSnapshotDraft(
      subscriptionId: sub.id,
      billedDate: DateTime(date.year, date.month, date.day),
      amount: gross,
      myShareAmount: myActual,
      currency: sub.currency,
      rateToBase: converter.rateToBase(sub.currency),
      paymentMethodId: sub.paymentMethodId,
    );
  }
}
