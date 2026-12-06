import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/presets/preset_repository.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/sync_controller.dart';

class SubscriptionFormScreen extends ConsumerStatefulWidget {
  const SubscriptionFormScreen({super.key, this.subscriptionId});

  final String? subscriptionId;

  @override
  ConsumerState<SubscriptionFormScreen> createState() =>
      _SubscriptionFormScreenState();
}

class _SubscriptionFormScreenState
    extends ConsumerState<SubscriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '0');
  final _cycleCountCtrl = TextEditingController(text: '1');
  final _totalSeatsCtrl = TextEditingController(text: '4');
  final _mySeatsCtrl = TextEditingController(text: '1');
  final _myShareCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _iconName = 'credit_card';
  String _brandColor = '#007AFF';
  String? _providerKey;
  String _subscriptionType = 'recurring';
  String _renewalMode = 'auto';
  String _currency = 'CNY';
  String _cycleUnit = 'month';
  DateTime _startDate = DateTime.now();
  DateTime? _nextBillingDate = DateTime.now().add(const Duration(days: 30));
  DateTime? _endDate;
  DateTime? _trialEndDate;
  bool _isShared = false;
  String? _categoryId;
  String? _paymentMethodId;
  List<int> _remindDays = [1, 3];
  bool _notifyEnabled = true;
  List<Map<String, dynamic>> _members = [];

  int? _existingCreatedMs;
  bool _loadingExisting = false;
  List<ServicePreset> _presets = const [];

  @override
  void initState() {
    super.initState();
    PresetRepository.loadAll().then((list) {
      if (mounted) setState(() => _presets = list);
    });
    if (widget.subscriptionId != null) {
      _loadExisting();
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
      _cycleCountCtrl.text = sub.billingCycleCount.toString();
      _totalSeatsCtrl.text = sub.totalSeats.toString();
      _mySeatsCtrl.text = sub.mySeats.toString();
      _myShareCtrl.text = sub.myShareAmount?.toString() ?? '';
      _urlCtrl.text = sub.url ?? '';
      _notesCtrl.text = sub.notes ?? '';
      _iconName = sub.iconName;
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
    _nameCtrl.dispose();
    _priceCtrl.dispose();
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
      final matchedCat = cats.where((c) => c.id == 'cat-${preset.category}').firstOrNull;
      if (matchedCat != null) {
        _categoryId = matchedCat.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                  if (widget.subscriptionId == null && _presets.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.choosePreset,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        TextButton(
                          onPressed: () => _openPresetSheet(context, l10n, cats),
                          child: Text(l10n.allPresets),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 86,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _presets.take(14).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (ctx, i) {
                          final p = _presets[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _applyPreset(p, cats),
                            child: SizedBox(
                              width: 72,
                              child: Column(
                                children: [
                                  BrandSquircle(
                                    iconName: p.icon,
                                    brandColorHex: p.color,
                                    size: 48,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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
                            onSelectionChanged: (val) => setState(() {
                              _subscriptionType = val.first;
                              if (_subscriptionType == 'one_time') {
                                _cycleUnit = 'once';
                              } else if (_cycleUnit == 'once') {
                                _cycleUnit = 'month';
                              }
                            }),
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
                                child: DropdownButtonFormField<String>(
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
                                          child: Text(c),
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
                                    onChanged: (v) =>
                                        setState(() => _cycleUnit = v ?? 'month'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SegmentedButton<String>(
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
                            onPick: (d) => setState(() => _startDate = d),
                          ),
                          if (_subscriptionType != 'one_time')
                            _DatePickerRow(
                              label: l10n.nextBillingDateLabel,
                              date: _nextBillingDate,
                              onPick: (d) =>
                                  setState(() => _nextBillingDate = d),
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
                                  avatar: const Icon(CupertinoIcons.add, size: 16),
                                  label: Text(l10n.addMember),
                                  onPressed: () => _addMemberDialog(context, l10n),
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
                          TextFormField(
                            controller: _urlCtrl,
                            decoration: InputDecoration(labelText: l10n.urlLabel),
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final items = _presets.where((p) {
            if (query.trim().isEmpty) return true;
            return p.name.toLowerCase().contains(query.toLowerCase()) ||
                p.key.toLowerCase().contains(query.toLowerCase());
          }).toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(CupertinoIcons.search),
                      hintText: l10n.searchHint,
                    ),
                    onChanged: (v) => setSheetState(() => query = v),
                  ),
                ),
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
    final count = int.tryParse(_cycleCountCtrl.text.trim()) ?? 1;
    final totalSeats = int.tryParse(_totalSeatsCtrl.text.trim()) ?? 1;
    final mySeats = int.tryParse(_mySeatsCtrl.text.trim()) ?? 1;
    final myShare = double.tryParse(_myShareCtrl.text.trim());

    await db.upsertSubscription(
      SubscriptionsCompanion(
        id: Value(id),
        name: Value(_nameCtrl.text.trim()),
        providerKey: Value(_providerKey),
        iconName: Value(_iconName),
        brandColor: Value(_brandColor),
        subscriptionType: Value(_subscriptionType),
        renewalMode: Value(_renewalMode),
        status: const Value('active'),
        price: Value(price),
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
        remindDaysBefore: Value(jsonEncode(_remindDays.isEmpty ? [1, 3] : _remindDays)),
        notifyEnabled: Value(_notifyEnabled),
        url: Value(_urlCtrl.text.trim().isEmpty ? null : _urlCtrl.text.trim()),
        notes:
            Value(_notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim()),
        createdAtMs: Value(_existingCreatedMs ?? now),
        updatedAtMs: Value(now),
        isDirty: const Value(true),
      ),
    );

    final allSubs = await db.getAllNonDeletedSubscriptions();
    await NotificationService.instance.rescheduleAll(allSubs);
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
  });

  final String label;
  final DateTime? date;
  final ValueChanged<DateTime> onPick;
  final bool allowClear;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final text = date == null ? '-' : AppDatabase.formatDate(date!);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (allowClear && date != null && onClear != null)
            IconButton(
              icon: const Icon(CupertinoIcons.xmark_circle, size: 18),
              onPressed: onClear,
            ),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2040),
        );
        if (picked != null) onPick(picked);
      },
    );
  }
}
