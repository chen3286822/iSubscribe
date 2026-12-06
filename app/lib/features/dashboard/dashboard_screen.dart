import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/providers/app_providers.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/sync_controller.dart';
import '../subscriptions/tier_renewal_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subsAsync = ref.watch(subscriptionsStreamProvider);
    final settings = ref.watch(userSettingsStreamProvider).asData?.value;
    final converter = ref.watch(currencyConverterProvider);
    final useMyShare = ref.watch(useMyShareProvider);
    final security = ref.watch(securityControllerProvider);
    final syncState = ref.watch(syncControllerProvider);
    final themeMode = ref.watch(themeModeProvider);

    final subs = subsAsync.asData?.value ?? [];
    final snapshots = subs.map(AppDatabase.toSubscriptionSnapshot).toList();
    final activeSnaps = snapshots.where((s) => s.status == 'active').toList();
    final trialCount =
        activeSnaps.where((s) => s.subscriptionType == 'trial').length;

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
    final annualTotal = monthlyTotal * 12.0;
    final baseSymbol = CurrencyConverter.symbolFor(converter.baseCurrency);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcomingEvents = BillingCalculator.projectEventsInRange(
      activeSnaps,
      converter,
      from: today.subtract(const Duration(days: 3)),
      to: today.add(const Duration(days: 45)),
      useMyShare: useMyShare,
    );

    String fmtMoney(double amount) {
      if (security.privacyMasked) return '••••';
      return '$baseSymbol${amount.toStringAsFixed(2)}';
    }

    final budget = settings?.monthlyBudget;
    final budgetRatio =
        (budget != null && budget > 0) ? (monthlyTotal / budget) : null;

    final isWide = MediaQuery.sizeOf(context).width >= 820;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              l10n.navDashboard,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
            ),
            const SizedBox(width: 10),
            if (!isWide) _CompactSyncBadge(syncState: syncState),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.privacyMaskTitle,
            icon: Icon(
              security.privacyMasked
                  ? CupertinoIcons.eye_slash
                  : CupertinoIcons.eye,
            ),
            onPressed: () =>
                ref.read(securityControllerProvider.notifier).togglePrivacyMask(),
          ),
          IconButton(
            tooltip: l10n.themeMode,
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? CupertinoIcons.sun_max
                  : CupertinoIcons.moon_stars,
            ),
            onPressed: () {
              final next = Theme.of(context).brightness == Brightness.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              ref.read(themeModeProvider.notifier).setMode(next);
            },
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
      body: subsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (_) => RefreshIndicator(
          onRefresh: () => ref.read(syncControllerProvider.notifier).syncNow(),
          child: ResponsivePageBody(
            maxWidth: 1400,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
              // KPI Bento Grid
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _MonthlyHeroCard(
                        l10n: l10n,
                        formattedAmount: fmtMoney(monthlyTotal),
                        useMyShare: useMyShare,
                        onToggleShare: () =>
                            ref.read(useMyShareProvider.notifier).toggle(),
                        budget: budget,
                        budgetRatio: budgetRatio,
                        baseSymbol: baseSymbol,
                        masked: security.privacyMasked,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: _AnnualSummaryCard(
                        l10n: l10n,
                        formattedAnnual: fmtMoney(annualTotal),
                        baseCurrency: converter.baseCurrency,
                        activeCount: activeSnaps.length,
                        trialCount: trialCount,
                      ),
                    ),
                  ],
                )
              else ...[
                _MonthlyHeroCard(
                  l10n: l10n,
                  formattedAmount: fmtMoney(monthlyTotal),
                  useMyShare: useMyShare,
                  onToggleShare: () =>
                      ref.read(useMyShareProvider.notifier).toggle(),
                  budget: budget,
                  budgetRatio: budgetRatio,
                  baseSymbol: baseSymbol,
                  masked: security.privacyMasked,
                ),
                const SizedBox(height: 12),
                _AnnualSummaryCard(
                  l10n: l10n,
                  formattedAnnual: fmtMoney(annualTotal),
                  baseCurrency: converter.baseCurrency,
                  activeCount: activeSnaps.length,
                  trialCount: trialCount,
                ),
              ],

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.upcomingRenewals,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  if (subs.isNotEmpty)
                    TextButton(
                      onPressed: () => context.go('/subscriptions'),
                      child: Text(l10n.itemsCount(subs.length)),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              if (subs.isEmpty)
                _EmptyDashboardCard(
                  l10n: l10n,
                  onAdd: () => context.push('/subscriptions/new'),
                )
              else if (upcomingEvents.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      l10n.noUpcomingRenewals,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                Builder(
                  builder: (context) {
                    final shownEvents = upcomingEvents.take(12).toList();
                    return ResponsiveCardGrid(
                      minCardWidth: 360,
                      maxColumns: 3,
                      spacing: 12,
                      runSpacing: 10,
                      itemCount: shownEvents.length,
                      itemBuilder: (context, index) {
                        final event = shownEvents[index];
                        final subModel = subs
                            .firstWhere((e) => e.id == event.subscription.id);
                        final diffDays = event.date.difference(today).inDays;
                        final dueLabel = diffDays == 0
                            ? l10n.dueToday
                            : diffDays > 0
                                ? l10n.dueInDays(diffDays)
                                : l10n.overdueDays(-diffDays);
                        final origSym = CurrencyConverter.symbolFor(
                          event.subscription.currency,
                        );

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.push(
                              '/subscriptions/${event.subscription.id}',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  BrandSquircle(
                                    iconName: event.subscription.iconName,
                                    brandColorHex:
                                        event.subscription.brandColor,
                                    iconUrl: event.subscription.iconUrl,
                                    serviceUrl: event.subscription.url,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          event.subscription.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          event.tierName != null
                                              ? '$dueLabel · ${event.nextTierName != null ? l10n.tierDowngradeSubtitle(event.tierName!, event.nextTierName!) : l10n.tierFinalExpirySubtitle(event.tierName!)}'
                                              : '$dueLabel · ${event.subscription.renewalMode == 'auto' ? l10n.autoRenew : l10n.manualRenew}'
                                                  '${event.subscription.isShared ? ' · AA' : ''}'
                                                  '${(event.subscription.voucherAmount ?? 0) > 0 ? ' · ${l10n.voucherDeductedBadge('$origSym${event.subscription.voucherAmount!.toStringAsFixed(0)}')}' : ''}'
                                                  '${event.subscription.renewalPrice != null ? ' · ${l10n.nextRenewalPriceBadge('$origSym${event.subscription.renewalPrice!.toStringAsFixed(0)}')}' : ''}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                        if (event.tierName != null ||
                                            event.isTrialEnd) ...[
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 5,
                                            runSpacing: 4,
                                            children: [
                                              if (event.tierName != null)
                                                _DashTagBadge(
                                                  text: event.tierName!,
                                                ),
                                              if (event.isTrialEnd)
                                                _DashTagBadge(
                                                  text: l10n.trialEndingBadge,
                                                ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        security.privacyMasked
                                            ? '••••'
                                            : (!event
                                                        .countsTowardsBillingTotal &&
                                                    event.tierName != null)
                                                ? '—'
                                                : '$origSym${event.amountInOriginal.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (event.countsTowardsBillingTotal &&
                                          event.subscription.currency !=
                                              converter.baseCurrency &&
                                          !security.privacyMasked)
                                        Text(
                                          '≈ $baseSymbol${event.amountInBase.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: l10n.recordPaymentNow,
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      CupertinoIcons.checkmark_circle,
                                      color: AppTheme.appleBlue,
                                    ),
                                    onPressed: () async {
                                      if (subModel.tiersJson != null &&
                                          subModel.tiersJson!.isNotEmpty) {
                                        final renewed =
                                            await showTierRenewalSheet(
                                          context,
                                          ref,
                                          subModel,
                                        );
                                        if (renewed && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                l10n.tierRenewSuccessSnack,
                                              ),
                                            ),
                                          );
                                        }
                                        return;
                                      }
                                      final db = ref.read(appDatabaseProvider);
                                      await db.recordPayment(
                                        subModel,
                                        billedDate: event.date,
                                      );
                                      final updated = await db
                                          .getAllNonDeletedSubscriptions();
                                      await NotificationService.instance
                                          .rescheduleAll(updated);
                                      ref
                                          .read(syncControllerProvider.notifier)
                                          .scheduleSyncAfterMutation();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              l10n.paymentRecordedSnack,
                                            ),
                                          ),
                                        );
                                      }
                                    },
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
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactSyncBadge extends StatelessWidget {
  const _CompactSyncBadge({required this.syncState});

  final SyncState syncState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOnline = syncState.isSyncConnected;
    final color = isOnline ? AppTheme.appleGreen : Colors.grey;
    final label = syncState.isWebdavConnected
        ? l10n.webdavSyncedBadge
        : (syncState.isNasConnected
            ? l10n.syncConnectedBadge
            : l10n.syncOfflineBadge);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _MonthlyHeroCard extends StatelessWidget {
  const _MonthlyHeroCard({
    required this.l10n,
    required this.formattedAmount,
    required this.useMyShare,
    required this.onToggleShare,
    required this.budget,
    required this.budgetRatio,
    required this.baseSymbol,
    required this.masked,
  });

  final AppLocalizations l10n;
  final String formattedAmount;
  final bool useMyShare;
  final VoidCallback onToggleShare;
  final double? budget;
  final double? budgetRatio;
  final String baseSymbol;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final clampedRatio = (budgetRatio ?? 0).clamp(0.0, 1.0);
    final barColor = (budgetRatio ?? 0) > 1.0
        ? AppTheme.appleRed
        : (budgetRatio ?? 0) > 0.8
            ? AppTheme.appleOrange
            : AppTheme.appleBlue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.monthlySpend,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: onToggleShare,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.appleBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      useMyShare ? l10n.myShareOnly : l10n.fullBillPrice,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.appleBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              formattedAmount,
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 14),
            if (budget != null && budget! > 0) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: clampedRatio,
                  minHeight: 8,
                  backgroundColor: barColor.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${l10n.monthlyBudget}: ${masked ? '••••' : '$baseSymbol${budget!.toStringAsFixed(0)}'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    l10n.budgetUsedPercent(
                      ((budgetRatio ?? 0) * 100).toStringAsFixed(0),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: barColor,
                    ),
                  ),
                ],
              ),
            ] else
              Text(
                l10n.noBudgetSet,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnnualSummaryCard extends StatelessWidget {
  const _AnnualSummaryCard({
    required this.l10n,
    required this.formattedAnnual,
    required this.baseCurrency,
    required this.activeCount,
    required this.trialCount,
  });

  final AppLocalizations l10n;
  final String formattedAnnual;
  final String baseCurrency;
  final int activeCount;
  final int trialCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.annualTotal,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    baseCurrency,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              formattedAnnual,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '${l10n.activeCountLabel}: $activeCount',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (trialCount > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.appleOrange.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.trialCountSuffix(trialCount),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.appleOrange,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboardCard extends StatelessWidget {
  const _EmptyDashboardCard({required this.l10n, required this.onAdd});

  final AppLocalizations l10n;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(
              CupertinoIcons.sparkles,
              size: 42,
              color: AppTheme.appleBlue,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.noSubscriptionsYet,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.noSubscriptionsDesc,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(CupertinoIcons.add),
              label: Text(l10n.addSubscription),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashTagBadge extends StatelessWidget {
  const _DashTagBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.appleOrange.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppTheme.appleOrange,
        ),
      ),
    );
  }
}
