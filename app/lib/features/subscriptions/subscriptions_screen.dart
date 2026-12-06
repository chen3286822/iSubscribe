import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/domain/tier_calculator.dart';
import '../../core/providers/app_providers.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/nas_phase23_api.dart';

class SubscriptionsScreen extends ConsumerStatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  ConsumerState<SubscriptionsScreen> createState() =>
      _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends ConsumerState<SubscriptionsScreen> {
  String _search = '';
  String _statusFilter = 'all';
  String? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subsAsync = ref.watch(subscriptionsStreamProvider);
    final pendingDrafts =
        ref.watch(pendingDraftCountProvider).asData?.value ?? 0;
    final cats = ref.watch(categoriesStreamProvider).asData?.value ?? [];
    final converter = ref.watch(currencyConverterProvider);
    final useMyShare = ref.watch(useMyShareProvider);
    final masked = ref.watch(securityControllerProvider).privacyMasked;
    final baseSymbol = CurrencyConverter.symbolFor(converter.baseCurrency);

    final subs = subsAsync.asData?.value ?? [];
    final filtered = subs.where((s) {
      if (_statusFilter != 'all' && s.status != _statusFilter) return false;
      if (_categoryFilter != null && s.categoryId != _categoryFilter) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final matchName = s.name.toLowerCase().contains(q);
        final matchNotes = (s.notes ?? '').toLowerCase().contains(q);
        if (!matchName && !matchNotes) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.navSubscriptions,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        actions: [
          IconButton(
            tooltip: l10n.aiImportTitle,
            icon: const Icon(CupertinoIcons.sparkles),
            onPressed: () => context.push('/subscriptions/ai-import'),
          ),
          IconButton(
            tooltip: l10n.draftInboxTitle,
            icon: Badge(
              isLabelVisible: pendingDrafts > 0,
              label: Text('$pendingDrafts'),
              child: const Icon(CupertinoIcons.tray),
            ),
            onPressed: () => context.push('/subscriptions/drafts'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => context.push('/subscriptions/new'),
              icon: const Icon(CupertinoIcons.add, size: 18),
              label: Text(l10n.addSubscription),
            ),
          ),
        ],
      ),
      body: ResponsivePageBody(
        maxWidth: 1400,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                  hintText: l10n.searchHint,
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChip(
                    label: l10n.allFilter,
                    selected: _statusFilter == 'all' && _categoryFilter == null,
                    onTap: () => setState(() {
                      _statusFilter = 'all';
                      _categoryFilter = null;
                    }),
                  ),
                  _FilterChip(
                    label: l10n.statusActive,
                    selected: _statusFilter == 'active',
                    onTap: () => setState(() {
                      _statusFilter =
                          _statusFilter == 'active' ? 'all' : 'active';
                    }),
                  ),
                  _FilterChip(
                    label: l10n.statusPaused,
                    selected: _statusFilter == 'paused',
                    onTap: () => setState(() {
                      _statusFilter =
                          _statusFilter == 'paused' ? 'all' : 'paused';
                    }),
                  ),
                  for (final c in cats)
                    _FilterChip(
                      label: c.name,
                      selected: _categoryFilter == c.id,
                      onTap: () => setState(() {
                        _categoryFilter = _categoryFilter == c.id ? null : c.id;
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: subsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(e.toString())),
                data: (_) {
                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.layers,
                              size: 48,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.noSubscriptionsYet,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => context.push('/subscriptions/new'),
                              child: Text(l10n.addSubscription),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ResponsiveCardGrid(
                    scrollable: true,
                    minCardWidth: 360,
                    maxColumns: 3,
                    spacing: 12,
                    runSpacing: 12,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      final snap = AppDatabase.toSubscriptionSnapshot(s);
                      final origAmt = BillingCalculator.effectiveAmount(
                        snap,
                        useMyShare: useMyShare,
                      );
                      final baseMonthly =
                          BillingCalculator.monthlyEquivalentInBase(
                        snap,
                        converter,
                        useMyShare: useMyShare,
                      );
                      final origSym = CurrencyConverter.symbolFor(s.currency);
                      final cycleText = _cycleSuffix(l10n, s);
                      final tierRes = snap.tiers.isNotEmpty
                          ? TierCalculator.resolve(snap.tiers)
                          : null;
                      final activeTier = tierRes?.activeEntry;
                      final String subtitleDateText;
                      if (tierRes != null && activeTier != null) {
                        final activeDate =
                            AppDatabase.formatDate(activeTier.tier.expiresAt);
                        if (tierRes.queuedEntries.length == 1) {
                          final q = tierRes.queuedEntries.first;
                          subtitleDateText = l10n.tierListSummaryTwo(
                            activeTier.tier.name,
                            activeDate,
                            q.tier.name,
                            AppDatabase.formatDate(q.tier.expiresAt),
                          );
                        } else if (tierRes.queuedEntries.length > 1 &&
                            tierRes.finalExpiresAt != null) {
                          subtitleDateText = l10n.tierListSummaryMany(
                            activeTier.tier.name,
                            activeDate,
                            tierRes.entries.length,
                            AppDatabase.formatDate(tierRes.finalExpiresAt!),
                          );
                        } else {
                          subtitleDateText =
                              '${activeTier.tier.name} · $activeDate';
                        }
                      } else {
                        subtitleDateText =
                            s.nextBillingDate ?? s.endDate ?? s.startDate;
                      }

                      final badges = <Widget>[
                        if (activeTier != null)
                          _TagBadge(
                            text: activeTier.tier.name,
                            color: AppTheme.appleOrange,
                          ),
                        if (s.subscriptionType == 'trial')
                          _TagBadge(
                            text: l10n.trialSub,
                            color: AppTheme.appleOrange,
                          )
                        else if (s.subscriptionType == 'one_time')
                          _TagBadge(
                            text: l10n.oneTimeBuyout,
                            color: AppTheme.appleBlue,
                          ),
                        if (s.voucherAmount != null && s.voucherAmount! > 0)
                          _TagBadge(
                            text: l10n.voucherDeductedBadge(
                              '$origSym${s.voucherAmount!.toStringAsFixed(0)}',
                            ),
                            color: AppTheme.appleGreen,
                          ),
                        if (s.renewalPrice != null)
                          _TagBadge(
                            text: l10n.nextRenewalPriceBadge(
                              '$origSym${s.renewalPrice!.toStringAsFixed(0)}',
                            ),
                            color: AppTheme.appleOrange,
                          ),
                        if (s.status != 'active')
                          _TagBadge(
                            text: _statusLabel(l10n, s.status),
                            color: Colors.grey,
                          ),
                      ];

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/subscriptions/${s.id}'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                BrandSquircle(
                                  iconName: s.iconName,
                                  brandColorHex: s.brandColor,
                                  iconUrl: s.iconUrl,
                                  serviceUrl: s.url,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$subtitleDateText'
                                        '${s.isShared ? ' · ${l10n.carpoolSeatsInfo(s.mySeats, s.totalSeats)}' : ''}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                      if (badges.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 5,
                                          runSpacing: 4,
                                          children: badges,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      masked
                                          ? '••••'
                                          : '$origSym${origAmt.toStringAsFixed(2)}$cycleText',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    if (s.subscriptionType != 'one_time' &&
                                        !masked)
                                      Text(
                                        '≈ $baseSymbol${baseMonthly.toStringAsFixed(2)}${l10n.perMonth}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _cycleSuffix(AppLocalizations l10n, Subscription s) {
    if (s.subscriptionType == 'one_time' || s.billingCycleUnit == 'once') {
      return '';
    }
    switch (s.billingCycleUnit) {
      case 'day':
        return l10n.perDay;
      case 'week':
        return l10n.perWeek;
      case 'year':
        return l10n.perYear;
      default:
        return l10n.perMonth;
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'paused':
        return l10n.statusPaused;
      case 'cancelled':
        return l10n.statusCancelled;
      case 'expired':
        return l10n.statusExpired;
      default:
        return l10n.statusActive;
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
      ),
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
