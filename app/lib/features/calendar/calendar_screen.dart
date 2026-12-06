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
import '../../core/widgets/responsive_layout.dart';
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
      body: ResponsivePageBody(
        maxWidth: 1360,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSplitDesktop = constraints.maxWidth >= 1040;
            final isWideCalendar = constraints.maxWidth >= 680;
            final calendarCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TableCalendar<ProjectedRenewalEvent>(
                  firstDay: DateTime(2020, 1, 1),
                  lastDay: DateTime(2035, 12, 31),
                  focusedDay: _focusedDay,
                  rowHeight: isWideCalendar ? 72 : 62,
                  daysOfWeekHeight: 24,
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
                                const Icon(
                                  CupertinoIcons.chevron_down,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    defaultBuilder: (ctx, day, focusedDay) => _buildDayCell(
                      ctx,
                      day,
                      dayItems:
                          grouped[DateTime(day.year, day.month, day.day)] ??
                              const [],
                      isWideCalendar: isWideCalendar,
                      masked: masked,
                      isSelected: false,
                      isToday: false,
                      isOutside: false,
                    ),
                    todayBuilder: (ctx, day, focusedDay) => _buildDayCell(
                      ctx,
                      day,
                      dayItems:
                          grouped[DateTime(day.year, day.month, day.day)] ??
                              const [],
                      isWideCalendar: isWideCalendar,
                      masked: masked,
                      isSelected: false,
                      isToday: true,
                      isOutside: false,
                    ),
                    selectedBuilder: (ctx, day, focusedDay) => _buildDayCell(
                      ctx,
                      day,
                      dayItems:
                          grouped[DateTime(day.year, day.month, day.day)] ??
                              const [],
                      isWideCalendar: isWideCalendar,
                      masked: masked,
                      isSelected: true,
                      isToday: isSameDay(day, DateTime.now()),
                      isOutside: false,
                    ),
                    outsideBuilder: (ctx, day, focusedDay) => _buildDayCell(
                      ctx,
                      day,
                      dayItems:
                          grouped[DateTime(day.year, day.month, day.day)] ??
                              const [],
                      isWideCalendar: isWideCalendar,
                      masked: masked,
                      isSelected: false,
                      isToday: false,
                      isOutside: true,
                    ),
                    markerBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  onDaySelected: (selected, focused) {
                    setState(() {
                      _selectedDay = selected;
                      _focusedDay = focused;
                    });
                  },
                  onPageChanged: (focused) =>
                      setState(() => _focusedDay = focused),
                ),
              ),
            );

            final dayDetailsHeader = Row(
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
            );

            Widget buildEventCard(ProjectedRenewalEvent e) {
              final origSym = CurrencyConverter.symbolFor(
                e.subscription.currency,
              );
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      context.push('/subscriptions/${e.subscription.id}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        BrandSquircle(
                          iconName: e.subscription.iconName,
                          brandColorHex: e.subscription.brandColor,
                          iconUrl: e.subscription.iconUrl,
                          serviceUrl: e.subscription.url,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      e.subscription.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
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
                                        color: AppTheme.appleOrange
                                            .withValues(alpha: 0.14),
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
                              const SizedBox(height: 3),
                              Text(
                                e.tierName != null
                                    ? (e.nextTierName != null
                                        ? l10n.tierDowngradeSubtitle(
                                            e.tierName!,
                                            e.nextTierName!,
                                          )
                                        : l10n.tierFinalExpirySubtitle(
                                            e.tierName!,
                                          ))
                                    : (e.isTrialEnd
                                        ? l10n.trialEndingBadge
                                        : (e.subscription.renewalMode == 'auto'
                                            ? l10n.autoRenew
                                            : l10n.manualRenew)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          masked
                              ? '••••'
                              : (!e.countsTowardsBillingTotal &&
                                      e.tierName != null)
                                  ? '—'
                                  : '$origSym${e.amountInOriginal.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final dayDetailsSection = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                dayDetailsHeader,
                const SizedBox(height: 10),
                if (dayEvents.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(l10n.noEventsOnDay),
                    ),
                  )
                else if (isSplitDesktop)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < dayEvents.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        buildEventCard(dayEvents[i]),
                      ],
                    ],
                  )
                else
                  ResponsiveCardGrid(
                    minCardWidth: 340,
                    maxColumns: 2,
                    spacing: 12,
                    runSpacing: 10,
                    itemCount: dayEvents.length,
                    itemBuilder: (_, i) => buildEventCard(dayEvents[i]),
                  ),
              ],
            );

            if (isSplitDesktop) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: calendarCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: dayDetailsSection),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                calendarCard,
                const SizedBox(height: 16),
                dayDetailsSection,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day, {
    required List<ProjectedRenewalEvent> dayItems,
    required bool isWideCalendar,
    required bool masked,
    required bool isSelected,
    required bool isToday,
    required bool isOutside,
  }) {
    final seen = <String>{};
    final unique = <ProjectedRenewalEvent>[];
    for (final ev in dayItems) {
      if (seen.add(ev.subscription.id)) {
        unique.add(ev);
      }
    }

    final hasEvents = unique.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    final textColor = isSelected
        ? Colors.white
        : isOutside
            ? scheme.onSurfaceVariant.withValues(alpha: 0.45)
            : isToday
                ? AppTheme.appleBlue
                : scheme.onSurface;

    final cellBg = isSelected
        ? AppTheme.appleBlue.withValues(alpha: 0.14)
        : hasEvents
            ? scheme.surfaceContainerHighest.withValues(
                alpha: isDark ? 0.55 : 0.65,
              )
            : Colors.transparent;

    final cellBorder = isSelected
        ? Border.all(color: AppTheme.appleBlue, width: 1.4)
        : hasEvents
            ? Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
                width: 0.9,
              )
            : null;

    final dayPillSize = isWideCalendar ? 26.0 : 24.0;
    final maxVisible = isWideCalendar ? 3 : 2;
    final iconSize = isWideCalendar ? 20.0 : 15.5;
    final visible = unique.take(maxVisible).toList();
    final extra = unique.length - visible.length;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isWideCalendar ? 2.5 : 1.5,
        vertical: isWideCalendar ? 3 : 2.5,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 2,
        vertical: isWideCalendar ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: cellBg,
        borderRadius: BorderRadius.circular(12),
        border: cellBorder,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: dayPillSize,
            height: dayPillSize,
            alignment: Alignment.center,
            decoration: isSelected
                ? const BoxDecoration(
                    color: AppTheme.appleBlue,
                    shape: BoxShape.circle,
                  )
                : isToday
                    ? BoxDecoration(
                        color: AppTheme.appleBlue.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      )
                    : null,
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: isWideCalendar ? 13 : 12,
                fontWeight:
                    isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
          if (visible.isNotEmpty) ...[
            const SizedBox(height: 3),
            Opacity(
              opacity: isOutside ? 0.55 : 1.0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Tooltip(
                      message: '${visible[i].subscription.name}'
                          '${masked ? '' : ' · ${CurrencyConverter.symbolFor(visible[i].subscription.currency)}${visible[i].amountInOriginal.toStringAsFixed(2)}'}',
                      child: BrandSquircle(
                        iconName: visible[i].subscription.iconName,
                        brandColorHex: visible[i].subscription.brandColor,
                        iconUrl: visible[i].subscription.iconUrl,
                        serviceUrl: visible[i].subscription.url,
                        size: iconSize,
                      ),
                    ),
                  ],
                  if (extra > 0) ...[
                    const SizedBox(width: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '+$extra',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
