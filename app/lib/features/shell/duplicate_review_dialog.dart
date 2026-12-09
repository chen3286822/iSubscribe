import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/sync/duplicate_review_controller.dart';
import '../../l10n/app_localizations.dart';

class DuplicateReviewDialog extends ConsumerWidget {
  const DuplicateReviewDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(duplicateReviewProvider);
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(duplicateReviewProvider.notifier);
    ref.listen(duplicateReviewProvider, (prev, next) {
      if (next.groups.isEmpty && (prev?.groups.isNotEmpty ?? false)) {
        Navigator.pop(context);
      }
    });

    return AlertDialog(
      title: Text(l10n.duplicateReviewTitle),
      content: SizedBox(
        width: 440,
        child: review.groups.isEmpty
            ? Text(l10n.duplicateReviewBody)
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.duplicateReviewBody),
                    const SizedBox(height: 12),
                    for (final group in review.groups) ...[
                      _GroupCard(
                        group: group,
                        busy: review.busy,
                        onMerge: (keepId) {
                          final drops = [
                            for (final item in group.items)
                              if (item.id != keepId) item.id,
                          ];
                          notifier.mergeKeeping(keepId, drops);
                        },
                        onDelete: notifier.deleteOne,
                        onKeepAll: () => notifier.keepGroup(group),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: review.busy
              ? null
              : () {
                  notifier.markPromptShown();
                  Navigator.pop(context);
                },
          child: Text(l10n.duplicateReviewLater),
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.busy,
    required this.onMerge,
    required this.onDelete,
    required this.onKeepAll,
  });

  final DuplicateReviewGroup group;
  final bool busy;
  final ValueChanged<String> onMerge;
  final ValueChanged<String> onDelete;
  final VoidCallback onKeepAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group.items.first.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final item in group.items) ...[
              Text(_detail(l10n, item)),
              Text(
                l10n.duplicateReviewUpdated(_formatTime(item.updatedAtMs)),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => onMerge(item.id),
                    child: Text(l10n.duplicateReviewMerge),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => onDelete(item.id),
                    child: Text(l10n.duplicateReviewDelete),
                  ),
                ],
              ),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: busy ? null : onKeepAll,
                child: Text(l10n.duplicateReviewKeepAll),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _detail(AppLocalizations l10n, Subscription item) {
    final cycle =
        '${l10n.cycleCountLabel} ${item.billingCycleCount} ${_unit(l10n, item.billingCycleUnit)}';
    final date = (item.nextBillingDate == null || item.nextBillingDate!.isEmpty)
        ? l10n.duplicateReviewNoDate
        : '${l10n.nextBillingDateLabel} ${item.nextBillingDate}';
    return '${item.price.toStringAsFixed(2)} ${item.currency} · $cycle · $date';
  }

  static String _unit(AppLocalizations l10n, String unit) {
    switch (unit) {
      case 'day':
        return l10n.unitDay;
      case 'week':
        return l10n.unitWeek;
      case 'year':
        return l10n.unitYear;
      case 'once':
        return l10n.unitOnce;
      default:
        return l10n.unitMonth;
    }
  }

  static String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}
