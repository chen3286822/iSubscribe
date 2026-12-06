import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/providers/app_providers.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widgets/apple_date_picker.dart';
import '../../l10n/app_localizations.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subs = ref.watch(subscriptionsStreamProvider).asData?.value ?? [];
    final converter = ref.watch(currencyConverterProvider);
    final useMyShare = ref.watch(useMyShareProvider);
    final masked = ref.watch(securityControllerProvider).privacyMasked;
    final baseSym = CurrencyConverter.symbolFor(converter.baseCurrency);

    final monthStart = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final monthEnd = DateTime(_focusedDay.year, _focusedDay.month + 1, 0);
    final events = BillingCalculator.projectEventsInRange(
      subs.map(AppDatabase.toSubscriptionSnapshot).toList(),
      converter,
      from: monthStart.subtract(const Duration(days: 7)),
      to: monthEnd.add(const Duration(days: 7)),
      useMyShare: useMyShare,
    );

    Map<DateTime, List<ProjectedRenewalEvent>> grouped = {};
    for (final e in events) {
      final key = DateTime(e.date.year, e.date.month, e.date.day);
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final selectedKey =
        DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
    final dayEvents = grouped[selectedKey] ?? const [];
    final hasBillableEvents =
        dayEvents.any((e) => e.countsTowardsBillingTotal);
    final dayTotal = dayEvents
        .where((e) => e.countsTowardsBillingTotal)
        .fold<double>(0.0, (sum, e) => sum + e.amountInBase);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.calendarTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TableCalendar<ProjectedRenewalEvent>(
                firstDay: DateTime(2020, 1, 1),
                lastDay: DateTime(2035, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
                eventLoader: (d) =>
                    grouped[DateTime(d.year, d.month, d.day)] ?? const [],
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
                calendarBuilders: CalendarBuilders(
                  headerTitleBuilder: (ctx, day) {
                    final isZh = Localizations.localeOf(ctx)
                        .languageCode
                        .startsWith('zh');
                    final title = isZh
                        ? '${day.year}年${day.month}月'
                        : '${day.year}-${day.month.toString().padLeft(2, '0')}';
                    return Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showYearMonthPicker(
                            ctx,
                            initialDate: _focusedDay,
                          );
                          if (picked != null) {
                            setState(() {
                              _focusedDay = picked;
                              _selectedDay = picked;
                            });
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(CupertinoIcons.chevron_down, size: 16),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                calendarStyle: CalendarStyle(
                  selectedDecoration: const BoxDecoration(
                    color: AppTheme.appleBlue,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: AppTheme.appleBlue.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: const BoxDecoration(
                    color: AppTheme.appleOrange,
                    shape: BoxShape.circle,
                  ),
                ),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                onPageChanged: (focused) => setState(() => _focusedDay = focused),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppDatabase.formatDate(selectedKey),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (hasBillableEvents)
                Text(
                  '${l10n.selectedDayTotal}: ${masked ? '••••' : '$baseSym${dayTotal.toStringAsFixed(2)}'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.appleBlue,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (dayEvents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(l10n.noEventsOnDay),
              ),
            )
          else
            ...dayEvents.map((e) {
              final origSym = CurrencyConverter.symbolFor(e.subscription.currency);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: BrandSquircle(
                      iconName: e.subscription.iconName,
                      brandColorHex: e.subscription.brandColor,
                      iconUrl: e.subscription.iconUrl,
                      serviceUrl: e.subscription.url,
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            e.subscription.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (e.tierName != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.appleOrange.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              e.tierName!,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.appleOrange,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      e.tierName != null
                          ? (e.nextTierName != null
                              ? l10n.tierDowngradeSubtitle(
                                  e.tierName!,
                                  e.nextTierName!,
                                )
                              : l10n.tierFinalExpirySubtitle(e.tierName!))
                          : (e.isTrialEnd
                              ? l10n.trialEndingBadge
                              : (e.subscription.renewalMode == 'auto'
                                  ? l10n.autoRenew
                                  : l10n.manualRenew)),
                    ),
                    trailing: Text(
                      masked
                          ? '••••'
                          : (!e.countsTowardsBillingTotal && e.tierName != null)
                              ? '—'
                              : '$origSym${e.amountInOriginal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () =>
                        context.push('/subscriptions/${e.subscription.id}'),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
