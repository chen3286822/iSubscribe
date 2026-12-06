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
import '../../core/domain/tier_calculator.dart';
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
  final _nameFocusNode = FocusNode();

  String _iconName = 'credit_card';
  String? _iconUrl;
  String _brandColor = '#007AFF';
  String? _providerKey;
  String? _selectedPresetCategory;
  bool _suppressNameSuggestions = false;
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
  bool _hasTiers = false;
  bool _hasRenewalPrice = false;
  bool _hasVoucher = false;
  List<SubscriptionTier> _tiers = [];
  final List<TextEditingController> _tierNameCtrls = [];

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
      _hasRenewalPrice = true;
      _renewalPriceCtrl.text = p.renewalPrice!.toString();
    }
    if (p.voucherAmount != null && p.voucherAmount! > 0) {
      _hasVoucher = true;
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
      _hasRenewalPrice = sub.renewalPrice != null;
      _voucherAmountCtrl.text = sub.voucherAmount?.toString() ?? '';
      _hasVoucher = sub.voucherAmount != null && sub.voucherAmount! > 0;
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
      final parsedTiers = SubscriptionTier.parseList(sub.tiersJson);
      if (parsedTiers.isNotEmpty) {
        _hasTiers = true;
        _setTiers(parsedTiers);
      }
    }
    if (mounted) setState(() => _loadingExisting = false);
  }

  @override
  void dispose() {
    _cycleCountCtrl.removeListener(_recomputeNextBillingIfAuto);
    _presetScrollCtrl.dispose();
    _nameFocusNode.dispose();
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
    for (final c in _tierNameCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _setTiers(List<SubscriptionTier> next) {
    for (final c in _tierNameCtrls) {
      c.dispose();
    }
    _tierNameCtrls.clear();
    _tiers = List<SubscriptionTier>.from(next);
    for (final t in _tiers) {
      _tierNameCtrls.add(TextEditingController(text: t.name));
    }
  }

  void _addTierItem({String name = '', DateTime? expiresAt}) {
    final fallbackDate = _nextBillingDate ??
        DateTime.now().add(const Duration(days: 30));
    final tier = SubscriptionTier(
      name: name,
      expiresAt: expiresAt ?? fallbackDate,
      deferOnHigherRenew: true,
      notifyEnabled: true,
    );
    setState(() {
      _tiers.add(tier);
      _tierNameCtrls.add(TextEditingController(text: name));
    });
    _syncPrimaryDateFromTiersIfNeeded();
  }

  void _removeTierItem(int index) {
    setState(() {
      _tiers.removeAt(index);
      final ctrl = _tierNameCtrls.removeAt(index);
      ctrl.dispose();
    });
    _syncPrimaryDateFromTiersIfNeeded();
  }

  void _moveTierItem(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _tiers.length) return;
    setState(() {
      final tier = _tiers.removeAt(index);
      _tiers.insert(target, tier);
      final ctrl = _tierNameCtrls.removeAt(index);
      _tierNameCtrls.insert(target, ctrl);
    });
    _syncPrimaryDateFromTiersIfNeeded();
  }

  List<SubscriptionTier> _collectCurrentTiers() {
    final out = <SubscriptionTier>[];
    for (var i = 0; i < _tiers.length; i++) {
      final name = _tierNameCtrls[i].text.trim();
      out.add(_tiers[i].copyWith(name: name));
    }
    return out;
  }

  void _syncPrimaryDateFromTiersIfNeeded({bool force = false}) {
    if (!_hasTiers || _tiers.isEmpty) return;
    final resolution = TierCalculator.resolve(_tiers);
    if (force || !_nextBillingManuallyEdited || _renewalMode == 'manual') {
      setState(() {
        if (_subscriptionType == 'one_time') {
          if (resolution.finalExpiresAt != null) {
            _endDate = resolution.finalExpiresAt;
          }
        } else if (resolution.primaryNextDate != null) {
          _nextBillingDate = resolution.primaryNextDate;
        }
      });
    }
  }

  List<String> _suggestedTierChips() {
    if (_providerKey != null) {
      final matched =
          _presets.where((p) => p.key == _providerKey).firstOrNull;
      if (matched != null && matched.suggestedTiers.isNotEmpty) {
        return matched.suggestedTiers;
      }
    }
    return const ['SVIP', 'VIP'];
  }

  void _applyPreset(ServicePreset preset, List<Category> cats) {
    setState(() {
      _providerKey = preset.key;
      _suppressNameSuggestions = true;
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
    _nameFocusNode.unfocus();
    _recomputeNextBillingIfAuto();
  }

  String _presetCategoryLabel(
    String key,
    String langCode,
    List<Category> cats,
  ) {
    final dbCat = cats.where((c) => c.id == 'cat-$key').firstOrNull;
    if (dbCat != null && dbCat.name.trim().isNotEmpty) {
      return dbCat.name;
    }
    for (final entry in PresetRepository.presetCategories) {
      if (entry.$1 == key) {
        return langCode.startsWith('zh') ? entry.$2 : entry.$3;
      }
    }
    return key;
  }

  String _cycleLabelShort(AppLocalizations l10n, String unit, int count) {
    final unitStr = switch (unit) {
      'day' => l10n.unitDay,
      'week' => l10n.unitWeek,
      'year' => l10n.unitYear,
      'once' => l10n.unitOnce,
      _ => l10n.unitMonth,
    };
    if (unit == 'once') return unitStr;
    return count > 1 ? '$count$unitStr' : unitStr;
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
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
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
                    Builder(
                      builder: (context) {
                        final availableCatKeys = PresetRepository
                            .presetCategories
                            .map((e) => e.$1)
                            .where(
                              (k) => _presets.any((p) => p.category == k),
                            )
                            .toList();
                        final visiblePresets = _selectedPresetCategory == null
                            ? _presets
                            : _presets
                                .where(
                                  (p) => p.category == _selectedPresetCategory,
                                )
                                .toList();

                        Widget buildPresetTile(
                          ServicePreset p, {
                          double width = 76,
                        }) {
                          final selected = _providerKey == p.key;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _applyPreset(p, cats),
                            child: Container(
                              width: width,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppTheme.appleBlue.withValues(alpha: 0.1)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? AppTheme.appleBlue
                                      : Colors.transparent,
                                  width: 1.4,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  BrandSquircle(
                                    iconName: p.icon,
                                    brandColorHex: p.color,
                                    serviceUrl: p.url,
                                    size: 46,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    p.name,
                                    maxLines: _selectedPresetCategory == null
                                        ? 1
                                        : 2,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? AppTheme.appleBlue
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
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
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    if (_selectedPresetCategory == null) ...[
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
                                              duration: const Duration(
                                                milliseconds: 220,
                                              ),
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
                                              duration: const Duration(
                                                milliseconds: 220,
                                              ),
                                              curve: Curves.easeOut,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                    TextButton(
                                      onPressed: () =>
                                          _openPresetSheet(context, l10n, cats),
                                      child: Text(
                                        '${l10n.allPresets} (${_presets.length})',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Builder(
                                  builder: (context) {
                                    final chips = <Widget>[
                                      ChoiceChip(
                                        label: Text(
                                          l10n.allFilter,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        showCheckmark: false,
                                        selected:
                                            _selectedPresetCategory == null,
                                        onSelected: (_) => setState(
                                          () => _selectedPresetCategory = null,
                                        ),
                                      ),
                                      for (final key in availableCatKeys)
                                        ChoiceChip(
                                          label: Text(
                                            _presetCategoryLabel(
                                              key,
                                              langCode,
                                              cats,
                                            ),
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          showCheckmark: false,
                                          selected:
                                              _selectedPresetCategory == key,
                                          onSelected: (_) => setState(() {
                                            _selectedPresetCategory =
                                                _selectedPresetCategory == key
                                                    ? null
                                                    : key;
                                          }),
                                        ),
                                    ];
                                    if (MediaQuery.sizeOf(context).width >=
                                        560) {
                                      return Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: chips,
                                      );
                                    }
                                    return SizedBox(
                                      height: 36,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: chips.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (_, i) => chips[i],
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                if (_selectedPresetCategory == null)
                                  SizedBox(
                                    height: 86,
                                    child: ListView.separated(
                                      controller: _presetScrollCtrl,
                                      scrollDirection: Axis.horizontal,
                                      itemCount: visiblePresets.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 6),
                                      itemBuilder: (ctx, i) =>
                                          buildPresetTile(visiblePresets[i]),
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final p in visiblePresets)
                                        buildPresetTile(p, width: 82),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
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
                                  focusNode: _nameFocusNode,
                                  decoration:
                                      InputDecoration(labelText: l10n.nameLabel),
                                  onChanged: (_) => setState(
                                    () => _suppressNameSuggestions = false,
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? l10n.nameLabel
                                          : null,
                                ),
                              ),
                            ],
                          ),
                          Builder(
                            builder: (context) {
                              final q = _nameCtrl.text.trim();
                              if (_suppressNameSuggestions || q.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              final exactPresetSelected = _providerKey != null &&
                                  _presets.any(
                                    (p) =>
                                        p.key == _providerKey &&
                                        p.name.trim().toLowerCase() ==
                                            q.toLowerCase(),
                                  );
                              if (exactPresetSelected) {
                                return const SizedBox.shrink();
                              }
                              final matches = PresetRepository.fuzzySearch(
                                _presets,
                                q,
                                limit: 6,
                              );
                              if (matches.isEmpty) {
                                return const SizedBox.shrink();
                              }

                              return Container(
                                margin: const EdgeInsets.only(top: 10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.appleBlue
                                        .withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        6,
                                        6,
                                        2,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            CupertinoIcons.sparkles,
                                            size: 13,
                                            color: AppTheme.appleBlue,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              l10n.matchingPresetsHint,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.appleBlue,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 28,
                                              minHeight: 28,
                                            ),
                                            icon: const Icon(
                                              CupertinoIcons.xmark,
                                              size: 14,
                                            ),
                                            onPressed: () => setState(
                                              () => _suppressNameSuggestions =
                                                  true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    for (var i = 0; i < matches.length; i++) ...[
                                      if (i > 0)
                                        const Divider(
                                          height: 1,
                                          indent: 12,
                                          endIndent: 12,
                                        ),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () =>
                                            _applyPreset(matches[i], cats),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              BrandSquircle(
                                                iconName: matches[i].icon,
                                                brandColorHex: matches[i].color,
                                                serviceUrl: matches[i].url,
                                                size: 30,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  matches[i].name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '${CurrencyConverter.symbolFor(matches[i].currency)}${matches[i].price.toStringAsFixed(matches[i].price.truncateToDouble() == matches[i].price ? 0 : 2)}/${_cycleLabelShort(l10n, matches[i].unit, matches[i].count)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                CupertinoIcons
                                                    .arrow_up_left_circle,
                                                size: 16,
                                                color: AppTheme.appleBlue,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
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
                          if (_subscriptionType == 'one_time') ...[
                            const SizedBox(height: 10),
                            Text(
                              l10n.oneTimePrepaidHint,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (_subscriptionType != 'one_time') ...[
                            const SizedBox(height: 12),
                            if (_hasTiers && _tiers.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  l10n.multiTierCycleHint,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.appleBlue
                                        .withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                            ],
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
                            const SizedBox(height: 6),
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(l10n.enableRenewalPriceSwitch),
                              value: _hasRenewalPrice,
                              onChanged: (v) => setState(() {
                                _hasRenewalPrice = v;
                                if (!v) _renewalPriceCtrl.clear();
                              }),
                            ),
                            if (_hasRenewalPrice) ...[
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
                              const SizedBox(height: 6),
                            ],
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(l10n.enableVoucherSwitch),
                              value: _hasVoucher,
                              onChanged: (v) => setState(() {
                                _hasVoucher = v;
                                if (!v) _voucherAmountCtrl.clear();
                              }),
                            ),
                            if (_hasVoucher) ...[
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
                              const SizedBox(height: 4),
                            ],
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

                  // Multi-Tier Stacked Membership Card (above Dates Card)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.multiTierToggleTitle),
                            subtitle: Text(
                              l10n.multiTierToggleSubtitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                            value: _hasTiers,
                            onChanged: (v) {
                              setState(() {
                                _hasTiers = v;
                                if (v && _tiers.isEmpty) {
                                  final suggestions = _suggestedTierChips();
                                  final baseDate = _nextBillingDate ??
                                      DateTime.now().add(
                                        const Duration(days: 30),
                                      );
                                  if (suggestions.length >= 2) {
                                    final startIdx =
                                        suggestions.length > 2 ? 1 : 0;
                                    _setTiers([
                                      SubscriptionTier(
                                        name: suggestions[startIdx],
                                        expiresAt: baseDate,
                                      ),
                                      SubscriptionTier(
                                        name: suggestions[startIdx + 1],
                                        expiresAt: baseDate,
                                      ),
                                    ]);
                                  } else {
                                    _setTiers([
                                      SubscriptionTier(
                                        name: suggestions.first,
                                        expiresAt: baseDate,
                                      ),
                                    ]);
                                  }
                                }
                              });
                              if (v) {
                                _syncPrimaryDateFromTiersIfNeeded();
                              }
                            },
                          ),
                          if (_hasTiers) ...[
                            const SizedBox(height: 6),
                            Text(
                              l10n.multiTierOrderHint,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  l10n.tierQuickPresetsLabel,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                for (final presetTier
                                    in _suggestedTierChips())
                                  ActionChip(
                                    label: Text('+ $presetTier'),
                                    onPressed: () {
                                      final exists = _tierNameCtrls.any(
                                        (c) =>
                                            c.text.trim().toLowerCase() ==
                                            presetTier.toLowerCase(),
                                      );
                                      if (!exists) {
                                        _addTierItem(name: presetTier);
                                      }
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < _tiers.length; i++) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (i == 0
                                                    ? AppTheme.appleOrange
                                                    : AppTheme.appleBlue)
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '#${i + 1}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: i == 0
                                                  ? AppTheme.appleOrange
                                                  : AppTheme.appleBlue,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextFormField(
                                            controller: _tierNameCtrls[i],
                                            decoration: InputDecoration(
                                              labelText: l10n.tierNameLabel,
                                              isDense: true,
                                            ),
                                            onChanged: (v) {
                                              _tiers[i] = _tiers[i].copyWith(
                                                name: v.trim(),
                                              );
                                            },
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: l10n.tierMoveUpTooltip,
                                          icon: const Icon(
                                            CupertinoIcons.arrow_up,
                                            size: 16,
                                          ),
                                          onPressed: i == 0
                                              ? null
                                              : () => _moveTierItem(i, -1),
                                        ),
                                        IconButton(
                                          tooltip: l10n.tierMoveDownTooltip,
                                          icon: const Icon(
                                            CupertinoIcons.arrow_down,
                                            size: 16,
                                          ),
                                          onPressed: i == _tiers.length - 1
                                              ? null
                                              : () => _moveTierItem(i, 1),
                                        ),
                                        IconButton(
                                          tooltip: l10n.delete,
                                          icon: const Icon(
                                            CupertinoIcons.trash,
                                            size: 16,
                                            color: AppTheme.appleRed,
                                          ),
                                          onPressed: _tiers.length <= 1
                                              ? null
                                              : () => _removeTierItem(i),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(
                                          '${l10n.tierExpiresAtLabel}:',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(width: 8),
                                        ActionChip(
                                          avatar: const Icon(
                                            CupertinoIcons.calendar,
                                            size: 15,
                                          ),
                                          label: Text(
                                            AppDatabase.formatDate(
                                              _tiers[i].expiresAt,
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.appleBlue,
                                            ),
                                          ),
                                          onPressed: () async {
                                            final picked =
                                                await showAppleDatePicker(
                                              context,
                                              initialDate: _tiers[i].expiresAt,
                                            );
                                            if (picked != null) {
                                              setState(() {
                                                _tiers[i] = _tiers[i].copyWith(
                                                  expiresAt: picked,
                                                );
                                              });
                                              _syncPrimaryDateFromTiersIfNeeded();
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        if (i > 0)
                                          FilterChip(
                                            label: Text(
                                              l10n.tierDeferOnHigherLabel,
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                            selected:
                                                _tiers[i].deferOnHigherRenew,
                                            onSelected: (on) {
                                              setState(() {
                                                _tiers[i] = _tiers[i].copyWith(
                                                  deferOnHigherRenew: on,
                                                );
                                              });
                                            },
                                          ),
                                        FilterChip(
                                          label: Text(
                                            l10n.tierNotifyLabel,
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                          selected: _tiers[i].notifyEnabled,
                                          onSelected: (on) {
                                            setState(() {
                                              _tiers[i] = _tiers[i].copyWith(
                                                notifyEnabled: on,
                                              );
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _addTierItem(),
                                  icon: const Icon(CupertinoIcons.add, size: 16),
                                  label: Text(l10n.addTierButton),
                                ),
                                if (_tiers.isNotEmpty &&
                                    _subscriptionType != 'one_time' &&
                                    _renewalMode == 'auto')
                                  TextButton(
                                    onPressed: () =>
                                        _syncPrimaryDateFromTiersIfNeeded(
                                      force: true,
                                    ),
                                    child: Text(l10n.tierSyncPrimaryDateAction),
                                  ),
                              ],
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DatePickerRow(
                            label: l10n.startDateLabel,
                            date: _startDate,
                            onPick: (d) {
                              setState(() => _startDate = d);
                              _recomputeNextBillingIfAuto();
                            },
                          ),
                          if (_hasTiers &&
                              _tiers.isNotEmpty &&
                              (_subscriptionType == 'one_time' ||
                                  _renewalMode == 'manual')) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.calendar_badge_plus,
                                    size: 16,
                                    color: AppTheme.appleBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.datesManagedByTiersHint(
                                        _collectCurrentTiers()
                                            .where((t) => t.name.isNotEmpty)
                                            .map(
                                              (t) =>
                                                  '${t.name} ${AppDatabase.formatDate(t.expiresAt)}',
                                            )
                                            .join(' → '),
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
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
                            if (_subscriptionType == 'one_time')
                              _DatePickerRow(
                                label: l10n.endDateLabel,
                                date: _endDate,
                                allowClear: true,
                                onPick: (d) => setState(() => _endDate = d),
                                onClear: () => setState(() => _endDate = null),
                              ),
                          ],
                          if (_subscriptionType == 'trial')
                            _DatePickerRow(
                              label: l10n.trialEndDateLabel,
                              date: _trialEndDate ??
                                  DateTime.now().add(const Duration(days: 7)),
                              onPick: (d) => setState(() => _trialEndDate = d),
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
          final catPool = selectedCat == null
              ? _presets
              : _presets.where((p) => p.category == selectedCat).toList();
          final items = query.trim().isEmpty
              ? catPool
              : PresetRepository.fuzzySearch(catPool, query, limit: 0);
          final presetCats = cats
              .where(
                (c) => _presets.any(
                  (p) => p.category == c.id.replaceFirst('cat-', ''),
                ),
              )
              .toList();
          final catChips = <Widget>[
            ChoiceChip(
              label: Text(l10n.allFilter),
              showCheckmark: false,
              selected: selectedCat == null,
              onSelected: (_) => setSheetState(() => selectedCat = null),
            ),
            for (final c in presetCats)
              ChoiceChip(
                label: Text(c.name),
                showCheckmark: false,
                selected: selectedCat == c.id.replaceFirst('cat-', ''),
                onSelected: (_) => setSheetState(() {
                  final key = c.id.replaceFirst('cat-', '');
                  selectedCat = selectedCat == key ? null : key;
                }),
              ),
          ];
          final isWideSheet = MediaQuery.sizeOf(ctx).width >= 520;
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
                if (isWideSheet)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: catChips,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: catChips.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => catChips[i],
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
    final validTiers = _hasTiers
        ? _collectCurrentTiers()
            .where((t) => t.name.trim().isNotEmpty)
            .toList(growable: false)
        : const <SubscriptionTier>[];
    final tiersEncoded = SubscriptionTier.encodeList(validTiers);
    final tierRes =
        validTiers.isNotEmpty ? TierCalculator.resolve(validTiers) : null;
    final effectiveNextBilling = _subscriptionType == 'one_time'
        ? null
        : (validTiers.isNotEmpty && _renewalMode == 'manual'
            ? tierRes?.primaryNextDate
            : (_nextBillingDate ?? tierRes?.primaryNextDate));
    final effectiveEndDate = _subscriptionType == 'one_time'
        ? (validTiers.isNotEmpty ? tierRes?.finalExpiresAt : _endDate)
        : _endDate;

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
          (_subscriptionType == 'one_time' || !_hasRenewalPrice)
              ? null
              : renewalPrice,
        ),
        voucherAmount: Value(
          (_subscriptionType == 'one_time' || !_hasVoucher)
              ? null
              : voucherAmount,
        ),
        currency: Value(_currency),
        billingCycleUnit: Value(_cycleUnit),
        billingCycleCount: Value(count > 0 ? count : 1),
        startDate: Value(AppDatabase.formatDate(_startDate)),
        nextBillingDate: Value(
          effectiveNextBilling == null
              ? null
              : AppDatabase.formatDate(effectiveNextBilling),
        ),
        endDate: Value(
          effectiveEndDate == null
              ? null
              : AppDatabase.formatDate(effectiveEndDate),
        ),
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
        tiersJson: Value(tiersEncoded),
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
