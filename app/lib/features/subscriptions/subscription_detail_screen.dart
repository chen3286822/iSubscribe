import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/domain/tier_calculator.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widget/widget_snapshot_service.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/sync_controller.dart';
import 'tier_renewal_sheet.dart';

class SubscriptionDetailScreen extends ConsumerWidget {
  const SubscriptionDetailScreen({super.key, required this.subscriptionId});

  final String subscriptionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subAsync = ref.watch(subscriptionByIdProvider(subscriptionId));
    final recordsAsync =
        ref.watch(billingRecordsStreamProvider(subscriptionId));
    final converter = ref.watch(currencyConverterProvider);

    return subAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
      data: (sub) {
        if (sub == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.subscriptionDetails)),
            body: Center(child: Text(l10n.noSubscriptionsYet)),
          );
        }

        final snap = AppDatabase.toSubscriptionSnapshot(sub);
        final myShareOrig =
            BillingCalculator.effectiveAmount(snap, useMyShare: true);
        final myShareBase = converter.convertToBase(myShareOrig, sub.currency);
        final origSym = CurrencyConverter.symbolFor(sub.currency);
        final baseSym = CurrencyConverter.symbolFor(converter.baseCurrency);
        final members = _parseMembers(sub.sharedMembersJson);
        final records = recordsAsync.asData?.value ?? [];
        final tierResolution = snap.tiers.isNotEmpty
            ? TierCalculator.resolve(snap.tiers)
            : null;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.subscriptionDetails),
            actions: [
              IconButton(
                tooltip: l10n.edit,
                icon: const Icon(CupertinoIcons.pencil),
                onPressed: () =>
                    context.push('/subscriptions/${sub.id}/edit'),
              ),
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(CupertinoIcons.trash, color: AppTheme.appleRed),
                onPressed: () => _confirmDelete(context, ref, l10n, sub),
              ),
            ],
          ),
          body: ResponsivePageBody(
            maxWidth: 880,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
              // Brand Hero
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      BrandSquircle(
                        iconName: sub.iconName,
                        brandColorHex: sub.brandColor,
                        iconUrl: sub.iconUrl,
                        serviceUrl: sub.url,
                        size: 64,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        sub.name,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (tierResolution?.activeEntry != null)
                            Chip(
                              backgroundColor:
                                  AppTheme.appleOrange.withValues(alpha: 0.14),
                              label: Text(
                                l10n.tierActiveBadge(
                                  tierResolution!.activeEntry!.tier.name,
                                ),
                                style: const TextStyle(
                                  color: AppTheme.appleOrange,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Chip(
                            label: Text(
                              sub.renewalMode == 'auto'
                                  ? l10n.autoRenew
                                  : l10n.manualRenew,
                            ),
                          ),
                          if (sub.nextBillingDate != null)
                            Chip(
                              label: Text(
                                '${l10n.nextBillingDateLabel}: ${sub.nextBillingDate}',
                              ),
                            ),
                          if (sub.trialEndDate != null)
                            Chip(
                              label: Text(
                                '${l10n.trialEndDateLabel}: ${sub.trialEndDate}',
                              ),
                            ),
                          if (sub.renewalPrice != null)
                            Chip(
                              backgroundColor:
                                  AppTheme.appleOrange.withValues(alpha: 0.14),
                              label: Text(
                                l10n.nextRenewalPriceBadge(
                                  '$origSym${sub.renewalPrice!.toStringAsFixed(2)}',
                                ),
                                style: const TextStyle(
                                  color: AppTheme.appleOrange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (sub.voucherAmount != null &&
                              sub.voucherAmount! > 0)
                            Chip(
                              backgroundColor:
                                  AppTheme.appleGreen.withValues(alpha: 0.14),
                              label: Text(
                                l10n.voucherDeductedBadge(
                                  '$origSym${sub.voucherAmount!.toStringAsFixed(2)}',
                                ),
                                style: const TextStyle(
                                  color: AppTheme.appleGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () async {
                                if (snap.tiers.isNotEmpty) {
                                  final renewed = await showTierRenewalSheet(
                                    context,
                                    ref,
                                    sub,
                                  );
                                  if (renewed && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.tierRenewSuccessSnack),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                final db = ref.read(appDatabaseProvider);
                                await db.recordPayment(sub);
                                final all =
                                    await db.getAllNonDeletedSubscriptions();
                                await NotificationService.instance
                                    .rescheduleAll(all);
                                await WidgetSnapshotService.syncFromDatabase(db);
                                ref
                                    .read(syncControllerProvider.notifier)
                                    .scheduleSyncAfterMutation();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.paymentRecordedSnack),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(CupertinoIcons.checkmark_circle),
                              label: Text(
                                snap.tiers.isNotEmpty
                                    ? l10n.tierRenewAction
                                    : l10n.recordPaymentNow,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () async {
                              final nextStatus =
                                  sub.status == 'paused' ? 'active' : 'paused';
                              final db = ref.read(appDatabaseProvider);
                              await db.upsertSubscription(
                                SubscriptionsCompanion(
                                  id: Value(sub.id),
                                  name: Value(sub.name),
                                  price: Value(sub.price),
                                  startDate: Value(sub.startDate),
                                  status: Value(nextStatus),
                                  createdAtMs: Value(sub.createdAtMs),
                                  updatedAtMs: Value(
                                    DateTime.now().millisecondsSinceEpoch,
                                  ),
                                  isDirty: const Value(true),
                                ),
                              );
                              await WidgetSnapshotService.syncFromDatabase(db);
                              ref
                                  .read(syncControllerProvider.notifier)
                                  .scheduleSyncAfterMutation();
                            },
                            child: Text(
                              sub.status == 'paused'
                                  ? l10n.resumeSubscription
                                  : l10n.pauseSubscription,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              if (tierResolution != null) ...[
                _TierTimelineCard(
                  l10n: l10n,
                  resolution: tierResolution,
                  onRenew: () async {
                    final renewed = await showTierRenewalSheet(
                      context,
                      ref,
                      sub,
                    );
                    if (renewed && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.tierRenewSuccessSnack),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 14),
              ],

              // Price & AA Split Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.priceAndShareCard,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.billTotal),
                          Text(
                            '$origSym${sub.price.toStringAsFixed(2)} ${sub.currency}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.appleBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.myShare,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.appleBlue,
                                  ),
                                ),
                                if (sub.isShared)
                                  Text(
                                    l10n.carpoolSeatsInfo(
                                      sub.mySeats,
                                      sub.totalSeats,
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$origSym${myShareOrig.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                    color: AppTheme.appleBlue,
                                  ),
                                ),
                                if (sub.currency != converter.baseCurrency)
                                  Text(
                                    '≈ $baseSym${myShareBase.toStringAsFixed(2)}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (sub.subscriptionType == 'one_time') ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.buyoutAmortization),
                            Text(
                              '$baseSym${BillingCalculator.buyoutDailyAmortizationInBase(snap, converter).toStringAsFixed(2)}${l10n.perDay}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.appleGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              if (sub.isShared && members.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.carpoolMembers,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < members.length; i++)
                              FilterChip(
                                selected: members[i]['paid'] == true,
                                label: Text(
                                  '${members[i]['name']} · $origSym${((members[i]['amount'] as num?) ?? 0).toStringAsFixed(1)} '
                                  '(${members[i]['paid'] == true ? l10n.memberPaid : l10n.memberUnpaid})',
                                ),
                                onSelected: (paid) async {
                                  members[i]['paid'] = paid;
                                  final db = ref.read(appDatabaseProvider);
                                  await db.upsertSubscription(
                                    SubscriptionsCompanion(
                                      id: Value(sub.id),
                                      name: Value(sub.name),
                                      price: Value(sub.price),
                                      startDate: Value(sub.startDate),
                                      sharedMembersJson:
                                          Value(jsonEncode(members)),
                                      createdAtMs: Value(sub.createdAtMs),
                                      updatedAtMs: Value(
                                        DateTime.now().millisecondsSinceEpoch,
                                      ),
                                      isDirty: const Value(true),
                                    ),
                                  );
                                  ref
                                      .read(syncControllerProvider.notifier)
                                      .scheduleSyncAfterMutation();
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.billingHistory,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      if (records.isEmpty)
                        Text(
                          l10n.noBillingHistory,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        ...records.map((r) {
                          final rSym = CurrencyConverter.symbolFor(r.currency);
                          final inBase = r.myShareAmount * r.rateToBase;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              CupertinoIcons.checkmark_alt_circle_fill,
                              color: AppTheme.appleGreen,
                            ),
                            title: Text(r.billedDate),
                            subtitle: r.notes != null ? Text(r.notes!) : null,
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$rSym${r.myShareAmount.toStringAsFixed(2)} ${r.currency}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (r.currency != converter.baseCurrency)
                                  Text(
                                    '≈ $baseSym${inBase.toStringAsFixed(2)}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  List<Map<String, dynamic>> _parseMembers(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Subscription sub,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmBody(sub.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.appleRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final db = ref.read(appDatabaseProvider);
      await db.softDeleteSubscription(sub.id);
      final remaining = await db.getAllNonDeletedSubscriptions();
      await NotificationService.instance.rescheduleAll(remaining);
      await WidgetSnapshotService.syncFromDatabase(db);
      ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
      if (context.mounted) {
        context.pop();
      }
    }
  }
}

class _TierTimelineCard extends StatelessWidget {
  const _TierTimelineCard({
    required this.l10n,
    required this.resolution,
    required this.onRenew,
  });

  final AppLocalizations l10n;
  final TierResolution resolution;
  final VoidCallback onRenew;

  static const List<Color> _palette = [
    AppTheme.appleOrange,
    AppTheme.appleBlue,
    Color(0xFF5856D6),
    AppTheme.appleGreen,
  ];

  @override
  Widget build(BuildContext context) {
    final segments = resolution.entries
        .where(
          (e) => e.state == TierState.active || e.state == TierState.queued,
        )
        .toList();
    final totalDays = segments.fold<int>(0, (s, e) => s + e.effectiveDays);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.tierTimelineTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: onRenew,
                  icon: const Icon(CupertinoIcons.arrow_up_circle, size: 16),
                  label: Text(l10n.tierRenewAction),
                ),
              ],
            ),
            if (segments.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      for (var i = 0; i < segments.length; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        Expanded(
                          flex: totalDays > 0
                              ? (segments[i].effectiveDays * 100 ~/ totalDays)
                                  .clamp(12, 100)
                              : 1,
                          child: Container(
                            color: _palette[segments[i].index % _palette.length],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            for (final entry in resolution.entries) ...[
              Builder(
                builder: (context) {
                  final color = switch (entry.state) {
                    TierState.active => _palette[entry.index % _palette.length],
                    TierState.queued => _palette[entry.index % _palette.length],
                    TierState.covered => Colors.grey,
                    TierState.expired => AppTheme.appleRed,
                  };
                  final stateLabel = switch (entry.state) {
                    TierState.active => l10n.tierStateActive,
                    TierState.queued =>
                      l10n.tierStateQueuedDays(entry.effectiveDays),
                    TierState.covered => l10n.tierStateCovered,
                    TierState.expired => l10n.tierStateExpired,
                  };
                  final dateText = AppDatabase.formatDate(entry.tier.expiresAt);
                  final subLabel = switch (entry.state) {
                    TierState.active =>
                      l10n.tierDaysRemaining(entry.effectiveDays),
                    TierState.queued when entry.effectiveStart != null =>
                      '${AppDatabase.formatDate(entry.effectiveStart!)} → $dateText',
                    _ => '',
                  };

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: entry.state == TierState.active
                                ? color
                                : Colors.transparent,
                            border: Border.all(color: color, width: 2),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      entry.tier.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      stateLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (subLabel.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    subLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              dateText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            if (entry.index > 0 || !entry.tier.notifyEnabled)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (entry.index > 0 &&
                                      entry.tier.deferOnHigherRenew)
                                    const Icon(
                                      CupertinoIcons.arrow_2_circlepath,
                                      size: 12,
                                      color: AppTheme.appleGreen,
                                    ),
                                  if (!entry.tier.notifyEnabled) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      CupertinoIcons.bell_slash,
                                      size: 12,
                                      color: Colors.grey,
                                    ),
                                  ],
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
