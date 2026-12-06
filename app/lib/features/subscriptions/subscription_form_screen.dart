import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/billing_calculator.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/presets/preset_repository.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_cache.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widget/widget_snapshot_service.dart';
import '../../core/widgets/apple_date_picker.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/nas_phase23_api.dart';
import '../../sync/sync_controller.dart';
import 'subscription_prefill.dart';

class SubscriptionFormScreen extends ConsumerStatefulWidget {
  const SubscriptionFormScreen({
    super.key,
    this.subscriptionId,
    this.prefill,
  });

  final String? subscriptionId;
  final SubscriptionPrefill? prefill;

  @override
  ConsumerState<SubscriptionFormScreen> createState() =>
      _SubscriptionFormScreenState();
}

class _SubscriptionFormScreenState
    extends ConsumerState<SubscriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '0');
  final _renewalPriceCtrl = TextEditingController();
  final _voucherAmountCtrl = TextEditingController();
  final _cycleCountCtrl = TextEditingController(text: '1');
  final _totalSeatsCtrl = TextEditingController(text: '4');
  final _mySeatsCtrl = TextEditingController(text: '1');
  final _myShareCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _presetScrollCtrl = ScrollController();

  String _iconName = 'credit_card';
  String? _iconUrl;
  String _brandColor = '#007AFF';
  String? _providerKey;
  String _subscriptionType = 'recurring';
  String _renewalMode = 'auto';
  String _currency = 'CNY';
  String _cycleUnit = 'month';
  DateTime _startDate = DateTime.now();
  late DateTime? _nextBillingDate;
  DateTime? _endDate;
  DateTime? _trialEndDate;
  bool _nextBillingManuallyEdited = false;
  bool _recordInitialPayment = false;
  bool _isShared = false;
  String? _categoryId;
  String? _paymentMethodId;
  List<int> _remindDays = [1, 3];
  bool _notifyEnabled = true;
  List<Map<String, dynamic>> _members = [];

  int? _existingCreatedMs;
  bool _loadingExisting = false;
  List<ServicePreset> _presets = PresetRepository.builtInPresets;

  @override
  void initState() {
    super.initState();
    _nextBillingDate = BillingCalculator.advanceBillingDate(
      _startDate,
      _cycleUnit,
      1,
    );
    _cycleCountCtrl.addListener(_recomputeNextBillingIfAuto);
    PresetRepository.loadAll().then((list) {
      if (mounted && list.isNotEmpty) setState(() => _presets = list);
    }).catchError((_) {});
    if (widget.subscriptionId != null) {
      _nextBillingManuallyEdited = true;
      _loadExisting();
    } else if (widget.prefill != null) {
      _applyPrefill(widget.prefill!);
    }
  }

  void _applyPrefill(SubscriptionPrefill p) {
    if (p.name != null && p.name!.isNotEmpty) {
      _nameCtrl.text = p.name!;
    }
    if (p.price != null) {
      _priceCtrl.text = p.price!.toString();
    }
    if (p.renewalPrice != null) {
      _renewalPriceCtrl.text = p.renewalPrice!.toString();
    }
    if (p.voucherAmount != null) {
      _voucherAmountCtrl.text = p.voucherAmount!.toString();
    }
    if (p.currency != null && p.currency!.isNotEmpty) {
      _currency = p.currency!;
    }
    if (p.subscriptionType != null && p.subscriptionType!.isNotEmpty) {
      _subscriptionType = p.subscriptionType!;
    }
    if (p.renewalMode != null && p.renewalMode!.isNotEmpty) {
      _renewalMode = p.renewalMode!;
    }
    if (p.billingCycleUnit != null && p.billingCycleUnit!.isNotEmpty) {
      _cycleUnit = p.billingCycleUnit!;
    }
    if (p.billingCycleCount != null && p.billingCycleCount! > 0) {
      _cycleCountCtrl.text = p.billingCycleCount!.toString();
    }
    if (p.startDate != null) {
      _startDate = p.startDate!;
    }
    if (p.nextBillingDate != null) {
      _nextBillingDate = p.nextBillingDate;
      _nextBillingManuallyEdited = true;
    } else {
      _recomputeNextBillingIfAuto();
    }
    if (p.trialEndDate != null) {
      _trialEndDate = p.trialEndDate;
    }
    if (p.url != null && p.url!.isNotEmpty) {
      _urlCtrl.text = p.url!;
      _iconUrl = BrandIconCache.defaultIconUrlForServiceUrl(p.url);
    }
    if (p.notes != null && p.notes!.isNotEmpty) {
      _notesCtrl.text = p.notes!;
    }
    if (p.providerKey != null) _providerKey = p.providerKey;
    if (p.iconName != null && p.iconName!.isNotEmpty) _iconName = p.iconName!;
    if (p.brandColor != null && p.brandColor!.isNotEmpty) {
      _brandColor = p.brandColor!;
    }
    if (p.categoryId != null) _categoryId = p.categoryId;
  }

  void _recomputeNextBillingIfAuto() {
    if (_nextBillingManuallyEdited || _subscriptionType == 'one_time') return;
    final count = int.tryParse(_cycleCountCtrl.text.trim()) ?? 1;
    final computed = BillingCalculator.advanceBillingDate(
      _startDate,
      _cycleUnit,
      count > 0 ? count : 1,
    );
    if (mounted) {
      setState(() => _nextBillingDate = computed);
    } else {
      _nextBillingDate = computed;
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingExisting = true);
    final db = ref.read(appDatabaseProvider);
    final subs = await db.getAllNonDeletedSubscriptions();
    final sub = subs.where((e) => e.id == widget.subscriptionId).firstOrNull;
    if (sub != null && mounted) {
      _existingCreatedMs = sub.createdAtMs;
      _nameCtrl.text = sub.name;
      _priceCtrl.text = sub.price.toString();
      _renewalPriceCtrl.text = sub.renewalPrice?.toString() ?? '';
      _voucherAmountCtrl.text = sub.voucherAmount?.toString() ?? '';
      _cycleCountCtrl.text = sub.billingCycleCount.toString();
      _totalSeatsCtrl.text = sub.totalSeats.toString();
      _mySeatsCtrl.text = sub.mySeats.toString();
      _myShareCtrl.text = sub.myShareAmount?.toString() ?? '';
      _urlCtrl.text = sub.url ?? '';
      _notesCtrl.text = sub.notes ?? '';
      _iconName = sub.iconName;
      _iconUrl = sub.iconUrl;
      _brandColor = sub.brandColor;
      _providerKey = sub.providerKey;
      _subscriptionType = sub.subscriptionType;
      _renewalMode = sub.renewalMode;
      _currency = sub.currency;
      _cycleUnit = sub.billingCycleUnit;
      _startDate = AppDatabase.parseDate(sub.startDate) ?? DateTime.now();
      _nextBillingDate = AppDatabase.parseDate(sub.nextBillingDate);
      _endDate = AppDatabase.parseDate(sub.endDate);
      _trialEndDate = AppDatabase.parseDate(sub.trialEndDate);
      _isShared = sub.isShared;
      _categoryId = sub.categoryId;
      _paymentMethodId = sub.paymentMethodId;
      _notifyEnabled = sub.notifyEnabled;
      try {
        final rawDays = jsonDecode(sub.remindDaysBefore) as List<dynamic>;
        _remindDays = rawDays.map((e) => (e as num).toInt()).toList();
      } catch (_) {}
      if (sub.sharedMembersJson != null && sub.sharedMembersJson!.isNotEmpty) {
        try {
          final rawMembers = jsonDecode(sub.sharedMembersJson!) as List<dynamic>;
          _members =
              rawMembers.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        } catch (_) {}
      }
    }
    if (mounted) setState(() => _loadingExisting = false);
  }

  @override
  void dispose() {
    _cycleCountCtrl.removeListener(_recomputeNextBillingIfAuto);
    _presetScrollCtrl.dispose();
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _renewalPriceCtrl.dispose();
    _voucherAmountCtrl.dispose();
    _cycleCountCtrl.dispose();
    _totalSeatsCtrl.dispose();
    _mySeatsCtrl.dispose();
    _myShareCtrl.dispose();
    _urlCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(ServicePreset preset, List<Category> cats) {
    setState(() {
      _providerKey = preset.key;
      _nameCtrl.text = preset.name;
      _iconName = preset.icon;
      _brandColor = preset.color;
      _priceCtrl.text = preset.price.toString();
      _currency = preset.currency;
      _cycleUnit = preset.unit;
      _cycleCountCtrl.text = preset.count.toString();
      _urlCtrl.text = preset.url;
      _iconUrl = BrandIconCache.defaultIconUrlForServiceUrl(preset.url);
      final matchedCat =
          cats.where((c) => c.id == 'cat-${preset.category}').firstOrNull;
      if (matchedCat != null) {
        _categoryId = matchedCat.id;
      }
    });
    _recomputeNextBillingIfAuto();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final cats = ref.watch(categoriesStreamProvider).asData?.value ?? [];
    final methods = ref.watch(paymentMethodsStreamProvider).asData?.value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subscriptionId == null
              ? l10n.addSubscription
              : l10n.editSubscription,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _save,
              child: Text(l10n.save),
            ),
          ),
        ],
      ),
      body: _loadingExisting
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  if (widget.subscriptionId == null && widget.prefill == null) ...[
                    Card(
                      child: ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.appleBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            CupertinoIcons.sparkles,
                            color: AppTheme.appleBlue,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          l10n.aiImportTitle,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          l10n.aiConfigDesc,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                        onTap: () => context.pushReplacement('/subscriptions/ai-import'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (widget.subscriptionId == null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  CupertinoIcons.sparkles,
                                  size: 16,
                                  color: AppTheme.appleBlue,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.choosePreset,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    CupertinoIcons.chevron_left,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    if (_presetScrollCtrl.hasClients) {
                                      _presetScrollCtrl.animateTo(
                                        (_presetScrollCtrl.offset - 220)
                                            .clamp(
                                          0.0,
                                          _presetScrollCtrl
                                              .position.maxScrollExtent,
                                        ),
                                        duration:
                                            const Duration(milliseconds: 220),
                                        curve: Curves.easeOut,
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    if (_presetScrollCtrl.hasClients) {
                                      _presetScrollCtrl.animateTo(
                                        (_presetScrollCtrl.offset + 220)
                                            .clamp(
                                          0.0,
                                          _presetScrollCtrl
                                              .position.maxScrollExtent,
                                        ),
                                        duration:
                                            const Duration(milliseconds: 220),
                                        curve: Curves.easeOut,
                                      );
                                    }
                                  },
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _openPresetSheet(context, l10n, cats),
                                  child: Text(
                                    '${l10n.allPresets} (${_presets.length})',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 84,
                              child: ListView.separated(
                                controller: _presetScrollCtrl,
                                scrollDirection: Axis.horizontal,
                                itemCount: _presets.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (ctx, i) {
                                  final p = _presets[i];
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _applyPreset(p, cats),
                                    child: SizedBox(
                                      width: 74,
                                      child: Column(
                                        children: [
                                          BrandSquircle(
                                            iconName: p.icon,
                                            brandColorHex: p.color,
                                            serviceUrl: p.url,
                                            size: 48,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            p.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                const TextStyle(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              BrandSquircle(
                                iconName: _iconName,
                                brandColorHex: _brandColor,
                                iconUrl: _iconUrl,
                                serviceUrl: _urlCtrl.text,
                                size: 48,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _nameCtrl,
                                  decoration:
                                      InputDecoration(labelText: l10n.nameLabel),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? l10n.nameLabel
                                          : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SegmentedButton<String>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: 'recurring',
                                label: Text(l10n.recurringSub),
                              ),
                              ButtonSegment(
                                value: 'trial',
                                label: Text(l10n.trialSub),
                              ),
                              ButtonSegment(
                                value: 'one_time',
                                label: Text(l10n.oneTimeBuyout),
                              ),
                            ],
                            selected: {_subscriptionType},
                            onSelectionChanged: (val) {
                              setState(() {
                                _subscriptionType = val.first;
                                if (_subscriptionType == 'one_time') {
                                  _cycleUnit = 'once';
                                } else if (_cycleUnit == 'once') {
                                  _cycleUnit = 'month';
                                }
                              });
                              _recomputeNextBillingIfAuto();
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _priceCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration:
                                      InputDecoration(labelText: l10n.priceLabel),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  icon: const Icon(
                                    CupertinoIcons.chevron_down,
                                    size: 16,
                                  ),
                                  initialValue: CurrencyConverter
                                          .defaultFallbackUsdRates
                                          .containsKey(_currency)
                                      ? _currency
                                      : 'CNY',
                                  decoration: InputDecoration(
                                    labelText: l10n.currencyLabel,
                                  ),
                                  items: CurrencyConverter
                                      .defaultFallbackUsdRates.keys
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(
                                            CurrencyConverter.labelFor(
                                              c,
                                              langCode,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _currency = v ?? 'CNY'),
                                ),
                              ),
                            ],
                          ),
                          if (_subscriptionType != 'one_time') ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _renewalPriceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: l10n.renewalPriceLabel,
                                hintText: l10n.renewalPriceHint,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _voucherAmountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: l10n.voucherAmountLabel,
                                hintText: l10n.voucherAmountHint,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _cycleCountCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.cycleCountLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _cycleUnit,
                                    icon: const Icon(
                                      CupertinoIcons.chevron_down,
                                      size: 16,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: l10n.cycleUnitLabel,
                                    ),
                                    items: [
                                      DropdownMenuItem(
                                        value: 'day',
                                        child: Text(l10n.unitDay),
                                      ),
                                      DropdownMenuItem(
                                        value: 'week',
                                        child: Text(l10n.unitWeek),
                                      ),
                                      DropdownMenuItem(
                                        value: 'month',
                                        child: Text(l10n.unitMonth),
                                      ),
                                      DropdownMenuItem(
                                        value: 'year',
                                        child: Text(l10n.unitYear),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      setState(() => _cycleUnit = v ?? 'month');
                                      _recomputeNextBillingIfAuto();
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SegmentedButton<String>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: 'auto',
                                  label: Text(l10n.autoRenew),
                                ),
                                ButtonSegment(
                                  value: 'manual',
                                  label: Text(l10n.manualRenew),
                                ),
                              ],
                              selected: {_renewalMode},
                              onSelectionChanged: (v) =>
                                  setState(() => _renewalMode = v.first),
                            ),
                          ],
                          if (widget.subscriptionId == null && widget.prefill == null) ...[
                    Card(
                      child: ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.appleBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            CupertinoIcons.sparkles,
                            color: AppTheme.appleBlue,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          l10n.aiImportTitle,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          l10n.aiConfigDesc,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                        onTap: () => context.pushReplacement('/subscriptions/ai-import'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (widget.subscriptionId == null) ...[
                            const SizedBox(height: 8),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(l10n.recordInitialPaymentLabel),
                              value: _recordInitialPayment,
                              onChanged: (v) => setState(
                                () => _recordInitialPayment = v ?? false,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Dates Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _DatePickerRow(
                            label: l10n.startDateLabel,
                            date: _startDate,
                            onPick: (d) {
                              setState(() => _startDate = d);
                              _recomputeNextBillingIfAuto();
                            },
                          ),
                          if (_subscriptionType != 'one_time')
                            _DatePickerRow(
                              label: l10n.nextBillingDateLabel,
                              date: _nextBillingDate,
                              trailingAction: _nextBillingManuallyEdited
                                  ? TextButton(
                                      onPressed: () {
                                        _nextBillingManuallyEdited = false;
                                        _recomputeNextBillingIfAuto();
                                      },
                                      child: Text(l10n.autoRecalculate),
                                    )
                                  : null,
                              onPick: (d) => setState(() {
                                _nextBillingManuallyEdited = true;
                                _nextBillingDate = d;
                              }),
                            ),
                          if (_subscriptionType == 'trial')
                            _DatePickerRow(
                              label: l10n.trialEndDateLabel,
                              date: _trialEndDate ??
                                  DateTime.now().add(const Duration(days: 7)),
                              onPick: (d) => setState(() => _trialEndDate = d),
                            ),
                          if (_subscriptionType == 'one_time')
                            _DatePickerRow(
                              label: l10n.endDateLabel,
                              date: _endDate,
                              allowClear: true,
                              onPick: (d) => setState(() => _endDate = d),
                              onClear: () => setState(() => _endDate = null),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // AA Carpool Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.isSharedLabel),
                            value: _isShared,
                            onChanged: (v) => setState(() => _isShared = v),
                          ),
                          if (_isShared) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _totalSeatsCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.totalSeatsLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _mySeatsCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.mySeatsLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _myShareCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: l10n.customMyShareLabel,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var i = 0; i < _members.length; i++)
                                  InputChip(
                                    label: Text(
                                      '${_members[i]['name']} (${_members[i]['amount']})',
                                    ),
                                    onDeleted: () =>
                                        setState(() => _members.removeAt(i)),
                                  ),
                                ActionChip(
                                  avatar:
                                      const Icon(CupertinoIcons.add, size: 16),
                                  label: Text(l10n.addMember),
                                  onPressed: () =>
                                      _addMemberDialog(context, l10n),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Category, Payment, Reminders & Notes
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String?>(
                            initialValue: cats.any((c) => c.id == _categoryId)
                                ? _categoryId
                                : null,
                            icon: const Icon(
                              CupertinoIcons.chevron_down,
                              size: 16,
                            ),
                            decoration:
                                InputDecoration(labelText: l10n.categoryLabel),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('-'),
                              ),
                              ...cats.map(
                                (c) => DropdownMenuItem<String?>(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _categoryId = v),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String?>(
                            initialValue:
                                methods.any((m) => m.id == _paymentMethodId)
                                    ? _paymentMethodId
                                    : null,
                            icon: const Icon(
                              CupertinoIcons.chevron_down,
                              size: 16,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.paymentMethodLabel,
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('-'),
                              ),
                              ...methods.map(
                                (m) => DropdownMenuItem<String?>(
                                  value: m.id,
                                  child: Text(m.name),
                                ),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _paymentMethodId = v),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.notifyEnabledLabel),
                            value: _notifyEnabled,
                            onChanged: (v) =>
                                setState(() => _notifyEnabled = v),
                          ),
                          if (_notifyEnabled) ...[
                            Text(
                              l10n.remindDaysLabel,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              children: [1, 3, 7, 14].map((d) {
                                final selected = _remindDays.contains(d);
                                return FilterChip(
                                  label: Text('${d}d'),
                                  selected: selected,
                                  onSelected: (on) {
                                    setState(() {
                                      if (on) {
                                        if (!_remindDays.contains(d)) {
                                          _remindDays.add(d);
                                        }
                                      } else {
                                        _remindDays.remove(d);
                                      }
                                      _remindDays.sort();
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _urlCtrl,
                                  decoration:
                                      InputDecoration(labelText: l10n.urlLabel),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                tooltip: l10n.fetchIconTooltip,
                                icon: const Icon(CupertinoIcons.cloud_download),
                                onPressed: () async {
                                  final autoIcon =
                                      BrandIconCache.defaultIconUrlForServiceUrl(
                                    _urlCtrl.text,
                                  );
                                  if (autoIcon == null) return;
                                  setState(() => _iconUrl = autoIcon);
                                  await BrandIconCache.instance.resolveIcon(
                                    iconUrl: autoIcon,
                                    serviceUrl: _urlCtrl.text,
                                    forceRefresh: true,
                                  );
                                  if (mounted) setState(() {});
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _notesCtrl,
                            maxLines: 2,
                            decoration:
                                InputDecoration(labelText: l10n.notesLabel),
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

  Future<void> _openPresetSheet(
    BuildContext context,
    AppLocalizations l10n,
    List<Category> cats,
  ) async {
    var query = '';
    String? selectedCat;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final items = _presets.where((p) {
            if (selectedCat != null && p.category != selectedCat) return false;
            if (query.trim().isEmpty) return true;
            return p.name.toLowerCase().contains(query.toLowerCase()) ||
                p.key.toLowerCase().contains(query.toLowerCase());
          }).toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(CupertinoIcons.search),
                      hintText: l10n.searchHint,
                    ),
                    onChanged: (v) => setSheetState(() => query = v),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(l10n.allFilter),
                          showCheckmark: false,
                          selected: selectedCat == null,
                          onSelected: (_) =>
                              setSheetState(() => selectedCat = null),
                        ),
                      ),
                      for (final c in cats)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.name),
                            showCheckmark: false,
                            selected:
                                selectedCat == c.id.replaceFirst('cat-', ''),
                            onSelected: (_) => setSheetState(() {
                              final key = c.id.replaceFirst('cat-', '');
                              selectedCat = selectedCat == key ? null : key;
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: GridView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 110,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final p = items[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          _applyPreset(p, cats);
                          Navigator.pop(ctx);
                        },
                        child: Column(
                          children: [
                            BrandSquircle(
                              iconName: p.icon,
                              brandColorHex: p.color,
                              serviceUrl: p.url,
                              size: 52,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              p.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _addMemberDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.addMember),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: l10n.usernameLabel),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.priceLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      setState(() {
        _members.add({
          'name': nameCtrl.text.trim(),
          'amount': double.tryParse(amtCtrl.text.trim()) ?? 0.0,
          'paid': false,
        });
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = widget.subscriptionId ?? const Uuid().v4();

    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;
    final renewalPrice = double.tryParse(_renewalPriceCtrl.text.trim());
    final voucherAmount = double.tryParse(_voucherAmountCtrl.text.trim());
    final count = int.tryParse(_cycleCountCtrl.text.trim()) ?? 1;
    final totalSeats = int.tryParse(_totalSeatsCtrl.text.trim()) ?? 1;
    final mySeats = int.tryParse(_mySeatsCtrl.text.trim()) ?? 1;
    final myShare = double.tryParse(_myShareCtrl.text.trim());
    final cleanUrl = _urlCtrl.text.trim();
    final effectiveIconUrl = _iconUrl ??
        BrandIconCache.defaultIconUrlForServiceUrl(
          cleanUrl.isEmpty ? null : cleanUrl,
        );

    await db.upsertSubscription(
      SubscriptionsCompanion(
        id: Value(id),
        name: Value(_nameCtrl.text.trim()),
        providerKey: Value(_providerKey),
        iconName: Value(_iconName),
        iconUrl: Value(effectiveIconUrl),
        brandColor: Value(_brandColor),
        subscriptionType: Value(_subscriptionType),
        renewalMode: Value(_renewalMode),
        status: const Value('active'),
        price: Value(price),
        renewalPrice: Value(
          _subscriptionType == 'one_time' ? null : renewalPrice,
        ),
        voucherAmount: Value(
          _subscriptionType == 'one_time' ? null : voucherAmount,
        ),
        currency: Value(_currency),
        billingCycleUnit: Value(_cycleUnit),
        billingCycleCount: Value(count > 0 ? count : 1),
        startDate: Value(AppDatabase.formatDate(_startDate)),
        nextBillingDate: Value(
          _subscriptionType == 'one_time' || _nextBillingDate == null
              ? null
              : AppDatabase.formatDate(_nextBillingDate!),
        ),
        endDate: Value(_endDate == null ? null : AppDatabase.formatDate(_endDate!)),
        trialEndDate: Value(
          _subscriptionType == 'trial' && _trialEndDate != null
              ? AppDatabase.formatDate(_trialEndDate!)
              : null,
        ),
        isShared: Value(_isShared),
        totalSeats: Value(totalSeats > 0 ? totalSeats : 1),
        mySeats: Value(mySeats > 0 ? mySeats : 1),
        myShareAmount: Value(myShare),
        sharedMembersJson:
            Value(_members.isEmpty ? null : jsonEncode(_members)),
        categoryId: Value(_categoryId),
        paymentMethodId: Value(_paymentMethodId),
        remindDaysBefore:
            Value(jsonEncode(_remindDays.isEmpty ? [1, 3] : _remindDays)),
        notifyEnabled: Value(_notifyEnabled),
        url: Value(cleanUrl.isEmpty ? null : cleanUrl),
        notes:
            Value(_notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim()),
        createdAtMs: Value(_existingCreatedMs ?? now),
        updatedAtMs: Value(now),
        isDirty: const Value(true),
      ),
    );

    if (widget.subscriptionId == null && _recordInitialPayment) {
      final created = (await db.getAllNonDeletedSubscriptions())
          .where((e) => e.id == id)
          .firstOrNull;
      if (created != null) {
        await db.recordInitialPayment(created);
      }
    }

    final allSubs = await db.getAllNonDeletedSubscriptions();
    await NotificationService.instance.rescheduleAll(allSubs);
    await WidgetSnapshotService.syncFromDatabase(db);
    final draftId = widget.prefill?.sourceDraftId;
    if (draftId != null) {
      final sync = ref.read(syncControllerProvider);
      if (sync.isNasConnected) {
        try {
          await NasPhase23Api.confirmDraft(
            serverUrl: sync.serverUrl,
            token: sync.token,
            id: draftId,
          );
          ref.invalidate(pendingDraftCountProvider);
        } catch (_) {}
      }
    }
    ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
    if (mounted) {
      context.pop();
    }
  }
}

class _DatePickerRow extends StatelessWidget {
  const _DatePickerRow({
    required this.label,
    required this.date,
    required this.onPick,
    this.allowClear = false,
    this.onClear,
    this.trailingAction,
  });

  final String label;
  final DateTime? date;
  final ValueChanged<DateTime> onPick;
  final bool allowClear;
  final VoidCallback? onClear;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final text = date == null ? '-' : AppDatabase.formatDate(date!);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?trailingAction,
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.appleBlue,
            ),
          ),
          if (allowClear && date != null && onClear != null)
            IconButton(
              icon: const Icon(CupertinoIcons.xmark_circle, size: 18),
              onPressed: onClear,
            ),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ),
      onTap: () async {
        final picked = await showAppleDatePicker(
          context,
          initialDate: date ?? DateTime.now(),
        );
        if (picked != null) onPick(picked);
      },
    );
  }
}
