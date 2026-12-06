import 'dart:convert';

import 'billing_calculator.dart';

enum TierState { active, queued, covered, expired }

/// Represents a single membership tier inside a stacked/deferred subscription.
class SubscriptionTier {
  SubscriptionTier({
    required this.name,
    required DateTime expiresAt,
    this.deferOnHigherRenew = true,
    this.notifyEnabled = true,
  }) : expiresAt = DateTime(expiresAt.year, expiresAt.month, expiresAt.day);

  final String name;
  final DateTime expiresAt;
  final bool deferOnHigherRenew;
  final bool notifyEnabled;

  SubscriptionTier copyWith({
    String? name,
    DateTime? expiresAt,
    bool? deferOnHigherRenew,
    bool? notifyEnabled,
  }) {
    return SubscriptionTier(
      name: name ?? this.name,
      expiresAt: expiresAt ?? this.expiresAt,
      deferOnHigherRenew: deferOnHigherRenew ?? this.deferOnHigherRenew,
      notifyEnabled: notifyEnabled ?? this.notifyEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'expires_at': _formatDate(expiresAt),
        'defer_on_higher_renew': deferOnHigherRenew,
        'notify_enabled': notifyEnabled,
      };

  static SubscriptionTier? fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String?)?.trim() ?? '';
    final rawDate = json['expires_at'] as String?;
    final expiresAt = _parseDate(rawDate);
    if (name.isEmpty || expiresAt == null) return null;
    return SubscriptionTier(
      name: name,
      expiresAt: expiresAt,
      deferOnHigherRenew: (json['defer_on_higher_renew'] as bool?) ?? true,
      notifyEnabled: (json['notify_enabled'] as bool?) ?? true,
    );
  }

  static List<SubscriptionTier> parseList(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      final out = <SubscriptionTier>[];
      for (final item in decoded) {
        if (item is Map) {
          final parsed = fromJson(Map<String, dynamic>.from(item));
          if (parsed != null) out.add(parsed);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static String? encodeList(List<SubscriptionTier> tiers) {
    if (tiers.isEmpty) return null;
    return jsonEncode(tiers.map((t) => t.toJson()).toList(growable: false));
  }

  static String _formatDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  static DateTime? _parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }
}

class TierTimelineEntry {
  const TierTimelineEntry({
    required this.tier,
    required this.index,
    required this.state,
    this.effectiveStart,
    required this.effectiveDays,
  });

  final SubscriptionTier tier;
  final int index;
  final TierState state;
  final DateTime? effectiveStart;
  final int effectiveDays;
}

class TierResolution {
  const TierResolution({
    required this.entries,
    required this.activeEntry,
    required this.queuedEntries,
    required this.finalExpiresAt,
    required this.primaryNextDate,
  });

  final List<TierTimelineEntry> entries;
  final TierTimelineEntry? activeEntry;
  final List<TierTimelineEntry> queuedEntries;
  final DateTime? finalExpiresAt;
  final DateTime? primaryNextDate;

  TierTimelineEntry? nextTierAfter(int index) {
    for (final entry in entries) {
      if (entry.index > index && entry.state == TierState.queued) {
        return entry;
      }
    }
    return null;
  }
}

/// Pure Dart resolver and calendar-cycle deferral engine for multi-tier memberships.
class TierCalculator {
  const TierCalculator._();

  static TierResolution resolve(
    List<SubscriptionTier> tiers, {
    DateTime? asOf,
  }) {
    if (tiers.isEmpty) {
      return const TierResolution(
        entries: [],
        activeEntry: null,
        queuedEntries: [],
        finalExpiresAt: null,
        primaryNextDate: null,
      );
    }

    final ref = asOf ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    var effectiveFloor = today;
    TierTimelineEntry? activeEntry;
    final entries = <TierTimelineEntry>[];
    final queuedEntries = <TierTimelineEntry>[];
    DateTime? maxNonExpired;
    DateTime? maxOverall;

    for (var i = 0; i < tiers.length; i++) {
      final tier = tiers[i];
      if (maxOverall == null || tier.expiresAt.isAfter(maxOverall)) {
        maxOverall = tier.expiresAt;
      }

      if (tier.expiresAt.isBefore(today)) {
        entries.add(
          TierTimelineEntry(
            tier: tier,
            index: i,
            state: TierState.expired,
            effectiveDays: 0,
          ),
        );
        continue;
      }

      if (maxNonExpired == null || tier.expiresAt.isAfter(maxNonExpired)) {
        maxNonExpired = tier.expiresAt;
      }

      if (activeEntry == null) {
        final days = tier.expiresAt.difference(today).inDays;
        final entry = TierTimelineEntry(
          tier: tier,
          index: i,
          state: TierState.active,
          effectiveStart: today,
          effectiveDays: days < 0 ? 0 : days,
        );
        activeEntry = entry;
        effectiveFloor = tier.expiresAt;
        entries.add(entry);
      } else if (tier.expiresAt.isAfter(effectiveFloor)) {
        final days = tier.expiresAt.difference(effectiveFloor).inDays;
        final entry = TierTimelineEntry(
          tier: tier,
          index: i,
          state: TierState.queued,
          effectiveStart: effectiveFloor,
          effectiveDays: days < 0 ? 0 : days,
        );
        queuedEntries.add(entry);
        effectiveFloor = tier.expiresAt;
        entries.add(entry);
      } else {
        entries.add(
          TierTimelineEntry(
            tier: tier,
            index: i,
            state: TierState.covered,
            effectiveDays: 0,
          ),
        );
      }
    }

    final finalExpiresAt = maxNonExpired ?? maxOverall;
    final primaryNextDate = activeEntry?.tier.expiresAt ?? finalExpiresAt;

    return TierResolution(
      entries: entries,
      activeEntry: activeEntry,
      queuedEntries: queuedEntries,
      finalExpiresAt: finalExpiresAt,
      primaryNextDate: primaryNextDate,
    );
  }

  static List<SubscriptionTier> renewTier(
    List<SubscriptionTier> tiers, {
    required int tierIndex,
    required String cycleUnit,
    required int cycleCount,
    DateTime? asOf,
  }) {
    if (tierIndex < 0 || tierIndex >= tiers.length) {
      return List<SubscriptionTier>.from(tiers);
    }

    final ref = asOf ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = tiers[tierIndex];
    final baseDate = !target.expiresAt.isBefore(today) ? target.expiresAt : today;
    final newTargetExpires = BillingCalculator.advanceBillingDate(
      baseDate,
      cycleUnit,
      cycleCount,
    );

    final out = <SubscriptionTier>[];
    for (var j = 0; j < tiers.length; j++) {
      final item = tiers[j];
      if (j < tierIndex) {
        out.add(item);
      } else if (j == tierIndex) {
        out.add(item.copyWith(expiresAt: newTargetExpires));
      } else {
        if (item.deferOnHigherRenew && !item.expiresAt.isBefore(today)) {
          final deferred = BillingCalculator.advanceBillingDate(
            item.expiresAt,
            cycleUnit,
            cycleCount,
          );
          out.add(item.copyWith(expiresAt: deferred));
        } else {
          out.add(item);
        }
      }
    }
    return out;
  }
}
