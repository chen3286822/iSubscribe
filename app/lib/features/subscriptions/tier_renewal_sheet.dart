import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/domain/tier_calculator.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widget/widget_snapshot_service.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/sync_controller.dart';

/// Opens a bottom sheet to renew/extend a specific membership tier with live deferral preview.
Future<bool> showTierRenewalSheet(
  BuildContext context,
  WidgetRef ref,
  Subscription sub,
) async {
  final tiers = SubscriptionTier.parseList(sub.tiersJson);
  if (tiers.isEmpty) return false;

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _TierRenewalSheet(sub: sub, tiers: tiers),
  );
  return result == true;
}

class _TierRenewalSheet extends ConsumerStatefulWidget {
  const _TierRenewalSheet({
    required this.sub,
    required this.tiers,
  });

  final Subscription sub;
  final List<SubscriptionTier> tiers;

  @override
  ConsumerState<_TierRenewalSheet> createState() => _TierRenewalSheetState();
}

class _TierRenewalSheetState extends ConsumerState<_TierRenewalSheet> {
  late int _selectedTierIndex;
  late String _durationKey; // '1m' | '3m' | '1y' | 'custom'
  late final TextEditingController _customDaysCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final resolution = TierCalculator.resolve(widget.tiers);
    _selectedTierIndex = resolution.activeEntry?.index ?? 0;

    if (widget.sub.billingCycleUnit == 'month' &&
        widget.sub.billingCycleCount == 1) {
      _durationKey = '1m';
    } else if (widget.sub.billingCycleUnit == 'month' &&
        widget.sub.billingCycleCount == 3) {
      _durationKey = '3m';
    } else if (widget.sub.billingCycleUnit == 'year' &&
        widget.sub.billingCycleCount == 1) {
      _durationKey = '1y';
    } else {
      _durationKey = '1y';
    }

    _customDaysCtrl = TextEditingController(text: '30');
    final snap = AppDatabase.toSubscriptionSnapshot(widget.sub);
    final defaultAmt =
        BillingCalculator.effectiveRenewalAmount(snap, useMyShare: true);
    _amountCtrl = TextEditingController(
      text: defaultAmt > 0 ? defaultAmt.toStringAsFixed(2) : '0',
    );
    _notesCtrl = TextEditingController();
    _customDaysCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _customDaysCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  (String unit, int count) _currentDuration() {
    switch (_durationKey) {
      case '1m':
        return ('month', 1);
      case '3m':
        return ('month', 3);
      case '1y':
        return ('year', 1);
      case 'custom':
        final days = int.tryParse(_customDaysCtrl.text.trim()) ?? 30;
        return ('day', days > 0 ? days : 1);
      default:
        return ('year', 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sym = CurrencyConverter.symbolFor(widget.sub.currency);
    final (unit, count) = _currentDuration();
    final previewTiers = TierCalculator.renewTier(
      widget.tiers,
      tierIndex: _selectedTierIndex,
      cycleUnit: unit,
      cycleCount: count,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.tierRenewSheetTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark_circle_fill),
                  onPressed: _saving ? null : () => Navigator.pop(context, false),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              l10n.tierRenewSelectTier,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < widget.tiers.length; i++)
                  ChoiceChip(
                    label: Text(widget.tiers[i].name),
                    selected: _selectedTierIndex == i,
                    onSelected: (_) => setState(() => _selectedTierIndex = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l10n.tierRenewDuration,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.tierDuration1Month),
                  selected: _durationKey == '1m',
                  onSelected: (_) => setState(() => _durationKey = '1m'),
                ),
                ChoiceChip(
                  label: Text(l10n.tierDuration3Months),
                  selected: _durationKey == '3m',
                  onSelected: (_) => setState(() => _durationKey = '3m'),
                ),
                ChoiceChip(
                  label: Text(l10n.tierDuration1Year),
                  selected: _durationKey == '1y',
                  onSelected: (_) => setState(() => _durationKey = '1y'),
                ),
                ChoiceChip(
                  label: Text(l10n.tierDurationCustom),
                  selected: _durationKey == 'custom',
                  onSelected: (_) => setState(() => _durationKey = 'custom'),
                ),
              ],
            ),
            if (_durationKey == 'custom') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _customDaysCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.tierRenewCustomDays,
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: '${l10n.tierRenewActualAmount} ($sym ${widget.sub.currency})',
                helperText: l10n.tierRenewActualAmountHint,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: InputDecoration(
                hintText: l10n.tierRenewNoteHint,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.appleBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tierRenewPreviewTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.appleBlue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < widget.tiers.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final before = widget.tiers[i];
                        final after = previewTiers[i];
                        final changed = before.expiresAt != after.expiresAt;
                        final deferred = changed && i > _selectedTierIndex;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  before.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                AppDatabase.formatDate(before.expiresAt),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  CupertinoIcons.arrow_right,
                                  size: 13,
                                ),
                              ),
                              Text(
                                AppDatabase.formatDate(after.expiresAt),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: changed
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: changed ? AppTheme.appleBlue : null,
                                ),
                              ),
                              if (deferred) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.appleGreen
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    l10n.tierRenewDeferredTag,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.appleGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _confirm,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.tierRenewConfirm),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final (unit, count) = _currentDuration();
      final actualAmt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
      final db = ref.read(appDatabaseProvider);
      await db.recordTierRenewal(
        widget.sub,
        tierIndex: _selectedTierIndex,
        cycleUnit: unit,
        cycleCount: count,
        actualAmount: actualAmt < 0 ? 0.0 : actualAmt,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      final allSubs = await db.getAllNonDeletedSubscriptions();
      await NotificationService.instance.rescheduleAll(allSubs);
      await WidgetSnapshotService.syncFromDatabase(db);
      ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
      if (mounted) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
