import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/providers/app_providers.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subs = ref.watch(subscriptionsStreamProvider).asData?.value ?? [];
    final records =
        ref.watch(billingRecordsStreamProvider(null)).asData?.value ?? [];
    final cats = ref.watch(categoriesStreamProvider).asData?.value ?? [];
    final methods = ref.watch(paymentMethodsStreamProvider).asData?.value ?? [];
    final converter = ref.watch(currencyConverterProvider);
    final useMyShare = ref.watch(useMyShareProvider);
    final masked = ref.watch(securityControllerProvider).privacyMasked;
    final baseSym = CurrencyConverter.symbolFor(converter.baseCurrency);

    final activeSnaps = subs
        .where((s) => s.status == 'active')
        .map(AppDatabase.toSubscriptionSnapshot)
        .toList();

    // Category aggregation
    final catMap = {for (final c in cats) c.id: c};
    final catTotals = <String, double>{};
    for (final s in activeSnaps) {
      final monthly = BillingCalculator.monthlyEquivalentInBase(
        s,
        converter,
        useMyShare: useMyShare,
      );
      if (monthly <= 0) continue;
      final key = s.categoryId ?? 'cat-other';
      catTotals[key] = (catTotals[key] ?? 0) + monthly;
    }
    final totalMonthly =
        catTotals.values.fold<double>(0.0, (sum, v) => sum + v);

    // Payment method aggregation
    final pmMap = {for (final m in methods) m.id: m};
    final pmTotals = <String, double>{};
    for (final s in activeSnaps) {
      final monthly = BillingCalculator.monthlyEquivalentInBase(
        s,
        converter,
        useMyShare: useMyShare,
      );
      if (monthly <= 0) continue;
      final key = s.paymentMethodId ?? 'pm-other';
      pmTotals[key] = (pmTotals[key] ?? 0) + monthly;
    }

    // 6-month trend (actual history records + current monthly estimate fallback)
    final now = DateTime.now();
    final monthKeys = List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - (5 - i), 1);
      final m = dt.month.toString().padLeft(2, '0');
      return '${dt.year}-$m';
    });
    final historyByMonth = <String, double>{};
    for (final r in records) {
      if (r.status != 'paid' || r.billedDate.length < 7) continue;
      final ym = r.billedDate.substring(0, 7);
      final amt = useMyShare ? r.myShareAmount : r.amount;
      historyByMonth[ym] = (historyByMonth[ym] ?? 0) + (amt * r.rateToBase);
    }

    // Buyout list
    final buyouts = activeSnaps
        .where((s) => s.subscriptionType == 'one_time' || s.billingCycleUnit == 'once')
        .toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;

    final paymentCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.paymentBreakdown,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (pmTotals.isEmpty)
              Text(
                '-',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...pmTotals.entries.map((entry) {
                final pm = pmMap[entry.key];
                final color = AppTheme.parseHexColor(
                  pm?.color ?? '#007AFF',
                );
                final ratio =
                    totalMonthly > 0 ? (entry.value / totalMonthly) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              pm?.name ?? entry.key,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            masked
                                ? '••••'
                                : '$baseSym${entry.value.toStringAsFixed(2)}${l10n.perMonth} (${(ratio * 100).toStringAsFixed(0)}%)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: color.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );

    final buyoutCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.buyoutRanking,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (buyouts.isEmpty)
              Text(
                l10n.noBuyouts,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...buyouts.map((b) {
                final daily = BillingCalculator.buyoutDailyAmortizationInBase(
                  b,
                  converter,
                  useMyShare: useMyShare,
                );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: BrandSquircle(
                    iconName: b.iconName,
                    brandColorHex: b.brandColor,
                    iconUrl: b.iconUrl,
                    serviceUrl: b.url,
                    size: 40,
                  ),
                  title: Text(
                    b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${AppDatabase.formatDate(b.startDate)} → ${b.endDate != null ? AppDatabase.formatDate(b.endDate!) : '∞'}',
                  ),
                  trailing: Text(
                    masked
                        ? '••••'
                        : '$baseSym${daily.toStringAsFixed(2)}${l10n.perDay}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.appleGreen,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.analyticsTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
      ),
      body: ResponsivePageBody(
        maxWidth: 1400,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CategoryDonutCard(
                      l10n: l10n,
                      catTotals: catTotals,
                      catMap: catMap,
                      totalMonthly: totalMonthly,
                      baseSym: baseSym,
                      masked: masked,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _MonthlyTrendCard(
                      l10n: l10n,
                      monthKeys: monthKeys,
                      historyByMonth: historyByMonth,
                      projectedMonthly: totalMonthly,
                      baseSym: baseSym,
                      masked: masked,
                    ),
                  ),
                ],
              )
            else ...[
              _CategoryDonutCard(
                l10n: l10n,
                catTotals: catTotals,
                catMap: catMap,
                totalMonthly: totalMonthly,
                baseSym: baseSym,
                masked: masked,
              ),
              const SizedBox(height: 14),
              _MonthlyTrendCard(
                l10n: l10n,
                monthKeys: monthKeys,
                historyByMonth: historyByMonth,
                projectedMonthly: totalMonthly,
                baseSym: baseSym,
                masked: masked,
              ),
            ],
            const SizedBox(height: 14),

            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: paymentCard),
                  const SizedBox(width: 14),
                  Expanded(child: buyoutCard),
                ],
              )
            else ...[
              paymentCard,
              const SizedBox(height: 14),
              buyoutCard,
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryDonutCard extends StatelessWidget {
  const _CategoryDonutCard({
    required this.l10n,
    required this.catTotals,
    required this.catMap,
    required this.totalMonthly,
    required this.baseSym,
    required this.masked,
  });

  final AppLocalizations l10n;
  final Map<String, double> catTotals;
  final Map<String, Category> catMap;
  final double totalMonthly;
  final String baseSym;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final entries = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.categoryBreakdown,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              const SizedBox(
                height: 150,
                child: Center(child: Text('-')),
              )
            else
              Row(
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 38,
                        sectionsSpace: 3,
                        sections: entries.map((e) {
                          final cat = catMap[e.key];
                          final color = AppTheme.parseHexColor(
                            cat?.color ?? '#007AFF',
                          );
                          return PieChartSectionData(
                            value: e.value,
                            color: color,
                            radius: 26,
                            showTitle: false,
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: entries.map((e) {
                        final cat = catMap[e.key];
                        final color =
                            AppTheme.parseHexColor(cat?.color ?? '#007AFF');
                        final pct = totalMonthly > 0
                            ? (e.value / totalMonthly * 100).toStringAsFixed(0)
                            : '0';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  cat?.name ?? e.key,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                masked
                                    ? '$pct%'
                                    : '$baseSym${e.value.toStringAsFixed(0)} ($pct%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({
    required this.l10n,
    required this.monthKeys,
    required this.historyByMonth,
    required this.projectedMonthly,
    required this.baseSym,
    required this.masked,
  });

  final AppLocalizations l10n;
  final List<String> monthKeys;
  final Map<String, double> historyByMonth;
  final double projectedMonthly;
  final String baseSym;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final values = monthKeys.map((ym) {
      final hist = historyByMonth[ym] ?? 0.0;
      return hist > 0 ? hist : projectedMonthly;
    }).toList();
    final maxVal = values.fold<double>(
      10.0,
      (prev, v) => v > prev ? v : prev,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.monthlyTrend,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  maxY: maxVal * 1.2,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= monthKeys.length) {
                            return const SizedBox.shrink();
                          }
                          final shortM = monthKeys[idx].substring(5);
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '$shortM月',
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < monthKeys.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: values[i],
                            width: 18,
                            borderRadius: BorderRadius.circular(6),
                            color: (historyByMonth[monthKeys[i]] ?? 0) > 0
                                ? AppTheme.appleBlue
                                : AppTheme.appleBlue.withValues(alpha: 0.35),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
