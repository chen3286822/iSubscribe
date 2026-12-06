import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Quick Apple-style Year + Month picker dialog (used on Calendar header tap).
Future<DateTime?> showYearMonthPicker(
  BuildContext context, {
  required DateTime initialDate,
  int minYear = 2015,
  int maxYear = 2040,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _YearMonthDialog(
      initialDate: initialDate,
      minYear: minYear,
      maxYear: maxYear,
    ),
  );
}

/// Apple-style date picker with direct Year & Month dropdowns + Today shortcut.
Future<DateTime?> showAppleDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  int minYear = 2015,
  int maxYear = 2040,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _AppleDateDialog(
      initialDate: initialDate,
      minYear: minYear,
      maxYear: maxYear,
    ),
  );
}

class _YearMonthDialog extends StatefulWidget {
  const _YearMonthDialog({
    required this.initialDate,
    required this.minYear,
    required this.maxYear,
  });

  final DateTime initialDate;
  final int minYear;
  final int maxYear;

  @override
  State<_YearMonthDialog> createState() => _YearMonthDialogState();
}

class _YearMonthDialogState extends State<_YearMonthDialog> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialDate.year.clamp(widget.minYear, widget.maxYear);
    _month = widget.initialDate.month;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');

    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l10n.selectYearMonth),
          TextButton(
            onPressed: () {
              final now = DateTime.now();
              Navigator.pop(context, DateTime(now.year, now.month, 1));
            },
            child: Text(l10n.jumpToToday),
          ),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(CupertinoIcons.chevron_left),
                  onPressed: _year > widget.minYear
                      ? () => setState(() => _year--)
                      : null,
                ),
                DropdownButton<int>(
                  value: _year,
                  underline: const SizedBox.shrink(),
                  icon: const Icon(CupertinoIcons.chevron_down, size: 15),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  items: [
                    for (var y = widget.minYear; y <= widget.maxYear; y++)
                      DropdownMenuItem(
                        value: y,
                        child: Text(isZh ? '$y 年' : '$y'),
                      ),
                  ],
                  onChanged: (y) {
                    if (y != null) setState(() => _year = y);
                  },
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.chevron_right),
                  onPressed: _year < widget.maxYear
                      ? () => setState(() => _year++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.6,
              children: [
                for (var m = 1; m <= 12; m++)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: m == _month
                          ? AppTheme.appleBlue
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      foregroundColor: m == _month
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () => Navigator.pop(
                      context,
                      DateTime(_year, m, 1),
                    ),
                    child: Text(isZh ? '$m月' : _shortMonthEn(m)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AppleDateDialog extends StatefulWidget {
  const _AppleDateDialog({
    required this.initialDate,
    required this.minYear,
    required this.maxYear,
  });

  final DateTime initialDate;
  final int minYear;
  final int maxYear;

  @override
  State<_AppleDateDialog> createState() => _AppleDateDialogState();
}

class _AppleDateDialogState extends State<_AppleDateDialog> {
  late int _viewYear;
  late int _viewMonth;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _viewYear = _selected.year.clamp(widget.minYear, widget.maxYear);
    _viewMonth = _selected.month;
  }

  void _shiftMonth(int delta) {
    final total = (_viewYear * 12) + (_viewMonth - 1) + delta;
    final nextY = (total ~/ 12).clamp(widget.minYear, widget.maxYear);
    final nextM = (total % 12) + 1;
    setState(() {
      _viewYear = nextY;
      _viewMonth = nextM;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstOfMonth = DateTime(_viewYear, _viewMonth, 1);
    final daysInMonth = DateTime(_viewYear, _viewMonth + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 1
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final weekdays = isZh
        ? const ['一', '二', '三', '四', '五', '六', '日']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                DropdownButton<int>(
                  value: _viewYear,
                  underline: const SizedBox.shrink(),
                  icon: const Icon(CupertinoIcons.chevron_down, size: 15),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  items: [
                    for (var y = widget.minYear; y <= widget.maxYear; y++)
                      DropdownMenuItem(
                        value: y,
                        child: Text(isZh ? '$y年' : '$y'),
                      ),
                  ],
                  onChanged: (y) {
                    if (y != null) setState(() => _viewYear = y);
                  },
                ),
                const SizedBox(width: 6),
                DropdownButton<int>(
                  value: _viewMonth,
                  underline: const SizedBox.shrink(),
                  icon: const Icon(CupertinoIcons.chevron_down, size: 15),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  items: [
                    for (var m = 1; m <= 12; m++)
                      DropdownMenuItem(
                        value: m,
                        child: Text(isZh ? '$m月' : _shortMonthEn(m)),
                      ),
                  ],
                  onChanged: (m) {
                    if (m != null) setState(() => _viewMonth = m);
                  },
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                  onPressed: () => _shiftMonth(-1),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(CupertinoIcons.chevron_right, size: 18),
                  onPressed: () => _shiftMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final w in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: totalCells,
              itemBuilder: (ctx, idx) {
                final dayNum = idx - leadingBlanks + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final cellDate = DateTime(_viewYear, _viewMonth, dayNum);
                final isSelected = cellDate == _selected;
                final isToday = cellDate == today;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _selected = cellDate),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.appleBlue : null,
                      shape: BoxShape.circle,
                      border: !isSelected && isToday
                          ? Border.all(color: AppTheme.appleBlue, width: 1.4)
                          : null,
                    ),
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontWeight: isSelected || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : (isToday ? AppTheme.appleBlue : null),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            setState(() {
              _selected = today;
              _viewYear = today.year.clamp(widget.minYear, widget.maxYear);
              _viewMonth = today.month;
            });
          },
          child: Text(l10n.jumpToToday),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _selected),
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}

String _shortMonthEn(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[month - 1];
}
