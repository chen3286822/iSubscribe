import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/calendar/icloud_calendar_controller.dart';
import '../../core/database/app_database.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/providers/app_providers.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/transfer/data_transfer_service.dart';
import '../../core/widgets/currency_flag_icon.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/self_hosted_backend.dart';
import '../../sync/sync_controller.dart';
import '../../sync/sync_provider.dart';
import '../../sync/webdav_backend.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _serverUrlCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _webdavUrlCtrl = TextEditingController();
  final _webdavDirCtrl = TextEditingController();
  final _webdavUserCtrl = TextEditingController();
  final _webdavPassCtrl = TextEditingController();
  bool _isRegisterTab = false;
  bool _busy = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final syncState = ref.read(syncControllerProvider);
    _serverUrlCtrl.text = syncState.serverUrl;
    _webdavUrlCtrl.text = syncState.webdavUrl;
    _webdavDirCtrl.text = syncState.webdavDir.isEmpty
        ? 'iSubscribe'
        : syncState.webdavDir;
    _webdavUserCtrl.text = syncState.webdavUsername;
    _webdavPassCtrl.text = syncState.webdavPassword;
  }

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _webdavUrlCtrl.dispose();
    _webdavDirCtrl.dispose();
    _webdavUserCtrl.dispose();
    _webdavPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final syncState = ref.watch(syncControllerProvider);
    final settings = ref.watch(userSettingsStreamProvider).asData?.value;
    final security = ref.watch(securityControllerProvider);
    final autoFetchIcons = ref.watch(autoFetchIconsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
      ),
      body: ResponsivePageBody(
        maxWidth: 880,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // 1. Data & Cloud Sync
            _SectionTitle(l10n.syncSection),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RadioGroup<SyncMode>(
                      groupValue: syncState.mode,
                      onChanged: (val) {
                        if (val == SyncMode.localOnly) {
                          ref
                              .read(syncControllerProvider.notifier)
                              .switchToLocalOnly();
                        } else if (val != null) {
                          ref
                              .read(syncControllerProvider.notifier)
                              .switchMode(val);
                        }
                      },
                      child: Column(
                        children: [
                          RadioListTile<SyncMode>(
                            contentPadding: EdgeInsets.zero,
                            value: SyncMode.localOnly,
                            title: Text(l10n.syncModeLocal),
                            subtitle: Text(l10n.syncModeLocalDesc),
                          ),
                          const Divider(),
                          RadioListTile<SyncMode>(
                            contentPadding: EdgeInsets.zero,
                            value: SyncMode.selfHosted,
                            title: Text(l10n.syncModeNas),
                            subtitle: Text(l10n.syncModeNasDesc),
                          ),
                          const Divider(),
                          RadioListTile<SyncMode>(
                            contentPadding: EdgeInsets.zero,
                            value: SyncMode.webdav,
                            title: Text(l10n.syncModeWebdav),
                            subtitle: Text(l10n.syncModeWebdavDesc),
                          ),
                        ],
                      ),
                    ),
                    if (syncState.mode == SyncMode.selfHosted) ...[
                      const SizedBox(height: 12),
                      if (syncState.isNasConnected)
                        _buildConnectedNasPanel(context, l10n, syncState)
                      else
                        _buildNasLoginPanel(context, l10n),
                    ],
                    if (syncState.mode == SyncMode.webdav) ...[
                      const SizedBox(height: 12),
                      if (syncState.isWebdavConnected) ...[
                        _buildConnectedWebdavPanel(context, l10n, syncState),
                        const SizedBox(height: 10),
                      ],
                      _buildWebdavFormPanel(context, l10n),
                    ],
                    if (_supportsIcloudCalendar) ...[
                      const Divider(),
                      _buildIcloudCalendarSwitch(context, l10n),
                    ],
                    if (_statusMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _statusMsg!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.appleBlue,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 1.5 Smart Import & Server Add-ons (Phase 2 & Phase 3)
            _SectionTitle(l10n.smartIntegrationsSection),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(CupertinoIcons.bell_circle),
                    title: Text(l10n.nasNotifiersTitle),
                    subtitle: Text(
                      l10n.nasNotifiersDesc,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => context.push('/settings/notifiers'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.sparkles),
                    title: Text(l10n.aiConfigTitle),
                    subtitle: Text(
                      l10n.aiConfigDesc,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => context.push('/settings/ai'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.mail),
                    title: Text(l10n.imapScannerTitle),
                    subtitle: Text(
                      l10n.imapScannerDesc,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => context.push('/settings/imap'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 2. Currency, Budget & FX Rates
            _SectionTitle(l10n.preferencesSection),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(l10n.baseCurrency),
                    trailing: DropdownButton<String>(
                      value: settings?.baseCurrency ?? 'CNY',
                      underline: const SizedBox.shrink(),
                      icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                      selectedItemBuilder: (_) => CurrencyConverter
                          .defaultFallbackUsdRates
                          .keys
                          .map(
                            (c) => Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: CurrencyLabelRow(
                                currency: c,
                                languageCode: locale.languageCode,
                              ),
                            ),
                          )
                          .toList(),
                      items: CurrencyConverter.defaultFallbackUsdRates.keys
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: CurrencyLabelRow(
                                currency: c,
                                languageCode: locale.languageCode,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          ref
                              .read(appDatabaseProvider)
                              .saveSettings(baseCurrency: v);
                          ref
                              .read(syncControllerProvider.notifier)
                              .scheduleSyncAfterMutation();
                        }
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.monthlyBudget),
                    trailing: Text(
                      settings?.monthlyBudget != null
                          ? '${CurrencyConverter.symbolFor(settings!.baseCurrency)}${settings.monthlyBudget!.toStringAsFixed(0)}'
                          : '-',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => _editBudgetDialog(context, l10n, settings),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.refreshRates),
                    trailing: const Icon(CupertinoIcons.refresh, size: 18),
                    onTap: () async {
                      final ok = await ref
                          .read(syncControllerProvider.notifier)
                          .refreshExchangeRatesOnline();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok ? l10n.actionSuccess : l10n.syncErrorBadge,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.customRatesTitle),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () =>
                        _editCustomRatesDialog(context, l10n, settings),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 3. Categories & Payment Methods (2 separate entries)
            _SectionTitle(l10n.categoriesAndPayments),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(CupertinoIcons.folder),
                    title: Text(l10n.manageCategories),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => _openCategoriesSheet(context, l10n),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.creditcard),
                    title: Text(l10n.managePaymentMethods),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => _openPaymentMethodsSheet(context, l10n),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.layers_alt),
                    title: Text(l10n.presetSourcesTitle),
                    subtitle: Text(
                      l10n.presetSourcesDesc,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => context.push('/settings/presets'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 4. Backup, Import & Export
            _SectionTitle(l10n.dataTransferSection),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(CupertinoIcons.share),
                    title: Text(l10n.exportJson),
                    onTap: () => _exportFile(isJson: true, l10n: l10n),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.tray_arrow_down),
                    title: Text(l10n.importJson),
                    onTap: () => _importFile(isJson: true, l10n: l10n),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.doc_plaintext),
                    title: Text(l10n.exportCsv),
                    onTap: () => _exportFile(isJson: false, l10n: l10n),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.doc_on_clipboard),
                    title: Text(l10n.importCsv),
                    onTap: () => _importFile(isJson: false, l10n: l10n),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 5. Privacy & Security
            _SectionTitle(l10n.securitySection),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(l10n.privacyMaskTitle),
                    value: security.privacyMasked,
                    onChanged: (_) => ref
                        .read(securityControllerProvider.notifier)
                        .togglePrivacyMask(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(l10n.appLockTitle),
                    value: security.lockEnabled,
                    onChanged: (on) async {
                      if (on) {
                        await _setupPinDialog(context, l10n);
                      } else {
                        await ref
                            .read(securityControllerProvider.notifier)
                            .setLock(enabled: false);
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(l10n.autoFetchIconsTitle),
                    subtitle: Text(l10n.autoFetchIconsSubtitle),
                    value: autoFetchIcons,
                    onChanged: (on) => ref
                        .read(autoFetchIconsProvider.notifier)
                        .setEnabled(on),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 6. Appearance & Language
            _SectionTitle(l10n.appearanceSection),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(l10n.themeMode),
                    trailing: DropdownButton<ThemeMode>(
                      value: themeMode,
                      underline: const SizedBox.shrink(),
                      icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                      items: [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text(l10n.themeSystem),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text(l10n.themeLight),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text(l10n.themeDark),
                        ),
                      ],
                      onChanged: (m) {
                        if (m != null) {
                          ref.read(themeModeProvider.notifier).setMode(m);
                        }
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.languageLabel),
                    trailing: DropdownButton<String>(
                      value: locale.languageCode,
                      underline: const SizedBox.shrink(),
                      icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                      items: [
                        DropdownMenuItem(value: 'zh', child: Text(l10n.langZh)),
                        DropdownMenuItem(value: 'en', child: Text(l10n.langEn)),
                      ],
                      onChanged: (code) {
                        if (code != null) {
                          ref
                              .read(localeProvider.notifier)
                              .setLocale(Locale(code));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 7. About & Compliance
            _SectionTitle(l10n.aboutSection),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(CupertinoIcons.shield),
                    title: Text(l10n.privacyPolicyTitle),
                    subtitle: Text(l10n.privacyPolicySubtitle),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(l10n.privacyPolicyTitle),
                        content: SingleChildScrollView(
                          child: Text(l10n.privacyPolicyBody),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(l10n.confirm),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.doc_text),
                    title: Text(l10n.openSourceLicensesTitle),
                    subtitle: Text(l10n.openSourceLicensesSubtitle),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                    ),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'iSubscribe',
                      applicationVersion: '1.0.0',
                      applicationLegalese: 'GNU AGPL-3.0 · Dual-Licensed · Copyright © 2026 chen3286822',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(CupertinoIcons.globe),
                    title: Text(l10n.fxAttributionTitle),
                    subtitle: Text(l10n.fxAttributionSubtitle),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _supportsIcloudCalendar {
    if (kIsWeb) return false;
    return Platform.isIOS || Platform.isMacOS;
  }

  Widget _buildIcloudCalendarSwitch(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final cal = ref.watch(icloudCalendarProvider);
    final error = cal.errorCode == null
        ? null
        : _icloudCalendarError(l10n, cal.errorCode!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Row(
            children: [
              Expanded(child: Text(l10n.icloudCalendarTitle)),
              if (cal.busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          subtitle: Text(l10n.icloudCalendarSubtitle),
          value: cal.enabled,
          onChanged: (!cal.loaded || cal.busy)
              ? null
              : (on) async {
                  final notifier = ref.read(icloudCalendarProvider.notifier);
                  if (on) {
                    await notifier.enable();
                  } else {
                    final confirmed = await _confirmRemoveIcloudCalendar(
                      context,
                      l10n,
                    );
                    if (!confirmed || !context.mounted) return;
                    await notifier.disable();
                  }
                },
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.appleOrange,
              ),
            ),
          ),
        if (cal.enabled) ...[
          if (cal.lastSyncedAtMs != null)
            Text(
              l10n.icloudCalendarSyncedAt(
                _formatSyncTimestamp(cal.lastSyncedAtMs!),
              ),
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          TextButton.icon(
            onPressed: cal.busy
                ? null
                : () =>
                      ref.read(icloudCalendarProvider.notifier).syncIfEnabled(),
            icon: const Icon(CupertinoIcons.refresh, size: 15),
            label: Text(l10n.icloudCalendarSyncNow),
          ),
        ],
      ],
    );
  }

  Future<bool> _confirmRemoveIcloudCalendar(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.icloudCalendarRemoveTitle),
        content: Text(l10n.icloudCalendarRemoveBody),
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
    return confirmed == true;
  }

  String _icloudCalendarError(AppLocalizations l10n, String code) {
    switch (code) {
      case 'permissionDenied':
        return l10n.icloudCalendarErrorPermission;
      case 'noIcloud':
        return l10n.icloudCalendarErrorNoIcloud;
      case 'unsupported':
        return l10n.icloudCalendarErrorUnsupported;
      default:
        return l10n.icloudCalendarErrorFailed;
    }
  }

  Widget _buildConnectedNasPanel(
    BuildContext context,
    AppLocalizations l10n,
    SyncState syncState,
  ) {
    final icsUrl = syncState.fullIcsUrl ?? '';
    final dirtyCount = ref.watch(pendingDirtyCountProvider).asData?.value ?? 0;
    final lastSyncText = syncState.lastSyncAtMs != null
        ? _formatSyncTimestamp(syncState.lastSyncAtMs!)
        : '—';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.appleGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_seal_fill,
                color: AppTheme.appleGreen,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${syncState.username} (${syncState.serverUrl})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                '${l10n.nasLastSyncAt}: $lastSyncText',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${l10n.nasServerVersion}: v${syncState.lastSyncVersion}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                dirtyCount > 0
                    ? l10n.nasPendingUploads(dirtyCount)
                    : l10n.nasAllUploaded,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: dirtyCount > 0
                      ? AppTheme.appleOrange
                      : AppTheme.appleGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        final res = await ref
                            .read(syncControllerProvider.notifier)
                            .syncNow();
                        if (mounted) {
                          setState(() {
                            _busy = false;
                            _statusMsg = res.success
                                ? '${l10n.syncConnectedBadge} · v${res.serverVersion ?? syncState.lastSyncVersion} (↑${res.pushedCount} ↓${res.pulledCount})'
                                : res.message;
                          });
                        }
                      },
                icon: const Icon(CupertinoIcons.refresh, size: 16),
                label: Text(l10n.syncNow),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _verifyNasCloudData(context, l10n, syncState),
                icon: const Icon(CupertinoIcons.cloud_upload, size: 16),
                label: Text(l10n.verifyNasData),
              ),
              OutlinedButton(
                onPressed: () =>
                    ref.read(syncControllerProvider.notifier).disconnectNas(),
                child: Text(l10n.logout),
              ),
            ],
          ),
          if (icsUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  l10n.icsCalendarUrl,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: l10n.icsSetupGuideTitle,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  icon: const Icon(
                    CupertinoIcons.question_circle,
                    size: 16,
                    color: AppTheme.appleBlue,
                  ),
                  onPressed: () => _showIcsGuideDialog(context, l10n, icsUrl),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(icsUrl, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: icsUrl));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.copiedToClipboard)),
                      );
                    }
                  },
                  icon: const Icon(CupertinoIcons.doc_on_doc, size: 15),
                  label: Text(l10n.copyLink),
                ),
                TextButton.icon(
                  onPressed: () =>
                      ref.read(syncControllerProvider.notifier).resetIcsToken(),
                  icon: const Icon(CupertinoIcons.arrow_2_circlepath, size: 15),
                  label: Text(l10n.resetLink),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatSyncTimestamp(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  Future<void> _verifyNasCloudData(
    BuildContext context,
    AppLocalizations l10n,
    SyncState syncState,
  ) async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final status = await SelfHostedBackend.fetchSyncStatus(
        serverUrl: syncState.serverUrl,
        token: syncState.token,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_shield_fill,
                color: AppTheme.appleGreen,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.nasCloudDataTitle)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.nasCloudSummary(
                    status.serverVersion,
                    status.subscriptionsCount,
                    status.activeSubscriptionsCount,
                    status.billingRecordsCount,
                    status.categoriesCount,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                if (status.recentSubscriptions.isEmpty)
                  Text(
                    l10n.nasNoRemoteSubscriptions,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: status.recentSubscriptions.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final item = status.recentSubscriptions[i];
                        final sym = CurrencyConverter.symbolFor(item.currency);
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(item.status),
                          trailing: Text(
                            '$sym${item.price.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.confirm),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _statusMsg = e.toString();
        });
      }
    }
  }

  Future<void> _showIcsGuideDialog(
    BuildContext context,
    AppLocalizations l10n,
    String icsUrl,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.icsSetupGuideTitle),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: SelectableText(
              l10n.icsSetupGuideBody(icsUrl),
              style: const TextStyle(height: 1.5, fontSize: 13.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: icsUrl));
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.copiedToClipboard)));
              }
            },
            child: Text(l10n.copyLink),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
  }

  Widget _buildNasLoginPanel(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _serverUrlCtrl,
          decoration: InputDecoration(
            labelText: l10n.nasServerUrl,
            hintText: l10n.nasUrlHint,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      final info = await SelfHostedBackend.checkHealth(
                        _serverUrlCtrl.text,
                      );
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _statusMsg = info.ok
                              ? 'OK (v${info.version}, register=${info.allowRegistration})'
                              : 'Error: ${info.error}';
                        });
                      }
                    },
              child: Text(l10n.testConnection),
            ),
            const SizedBox(width: 10),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(l10n.login)),
                ButtonSegment(value: true, label: Text(l10n.register)),
              ],
              selected: {_isRegisterTab},
              onSelectionChanged: (v) =>
                  setState(() => _isRegisterTab = v.first),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_isRegisterTab) ...[
          TextField(
            controller: _usernameCtrl,
            decoration: InputDecoration(labelText: l10n.usernameLabel),
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: _emailCtrl,
          decoration: InputDecoration(
            labelText: _isRegisterTab ? l10n.emailLabel : l10n.usernameOrEmail,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: InputDecoration(labelText: l10n.passwordLabel),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  setState(() {
                    _busy = true;
                    _statusMsg = null;
                  });
                  try {
                    final session = _isRegisterTab
                        ? await SelfHostedBackend.register(
                            serverUrl: _serverUrlCtrl.text,
                            username: _usernameCtrl.text,
                            email: _emailCtrl.text,
                            password: _passwordCtrl.text,
                          )
                        : await SelfHostedBackend.login(
                            serverUrl: _serverUrlCtrl.text,
                            identifier: _emailCtrl.text,
                            password: _passwordCtrl.text,
                          );
                    await ref
                        .read(syncControllerProvider.notifier)
                        .bindNasSession(session);
                    if (mounted) {
                      setState(() {
                        _busy = false;
                        _statusMsg = l10n.syncConnectedBadge;
                      });
                    }
                  } catch (e) {
                    if (mounted) {
                      setState(() {
                        _busy = false;
                        _statusMsg = e.toString();
                      });
                    }
                  }
                },
          child: Text(_isRegisterTab ? l10n.register : l10n.login),
        ),
      ],
    );
  }

  Widget _buildConnectedWebdavPanel(
    BuildContext context,
    AppLocalizations l10n,
    SyncState syncState,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.appleGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_seal_fill,
                color: AppTheme.appleGreen,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.webdavConnectedLabel(
                    syncState.webdavUsername,
                    syncState.webdavDir,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        final res = await ref
                            .read(syncControllerProvider.notifier)
                            .syncNow();
                        if (mounted) {
                          setState(() {
                            _busy = false;
                            _statusMsg = res.success
                                ? '${l10n.webdavSyncedBadge} (↑${res.pushedCount} ↓${res.pulledCount})'
                                : res.message;
                          });
                        }
                      },
                icon: const Icon(CupertinoIcons.refresh, size: 16),
                label: Text(l10n.syncNow),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => ref
                    .read(syncControllerProvider.notifier)
                    .disconnectWebDav(),
                child: Text(l10n.webdavDisconnect),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebdavFormPanel(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _webdavUrlCtrl,
          decoration: InputDecoration(
            labelText: l10n.webdavServerUrl,
            hintText: l10n.webdavUrlHint,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _webdavDirCtrl,
          decoration: InputDecoration(
            labelText: l10n.webdavRemoteDir,
            hintText: 'iSubscribe',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _webdavUserCtrl,
          decoration: InputDecoration(labelText: l10n.usernameOrEmail),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _webdavPassCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: l10n.passwordLabel,
            hintText: l10n.webdavPasswordHint,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() {
                        _busy = true;
                        _statusMsg = null;
                      });
                      final res = await WebDavBackend.testConnection(
                        WebDavConfig(
                          serverUrl: _webdavUrlCtrl.text,
                          remoteDir: _webdavDirCtrl.text,
                          username: _webdavUserCtrl.text,
                          password: _webdavPassCtrl.text,
                        ),
                      );
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _statusMsg = res.ok
                              ? l10n.actionSuccess
                              : 'Error: ${res.message}';
                        });
                      }
                    },
              child: Text(l10n.testConnection),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() {
                          _busy = true;
                          _statusMsg = null;
                        });
                        final res = await ref
                            .read(syncControllerProvider.notifier)
                            .bindWebDav(
                              WebDavConfig(
                                serverUrl: _webdavUrlCtrl.text,
                                remoteDir: _webdavDirCtrl.text,
                                username: _webdavUserCtrl.text,
                                password: _webdavPassCtrl.text,
                              ),
                            );
                        if (mounted) {
                          setState(() {
                            _busy = false;
                            _statusMsg = res.success
                                ? '${l10n.webdavSyncedBadge} (↑${res.pushedCount} ↓${res.pulledCount})'
                                : res.message;
                          });
                        }
                      },
                child: Text(l10n.webdavSaveAndSync),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _editBudgetDialog(
    BuildContext context,
    AppLocalizations l10n,
    UserSetting? settings,
  ) async {
    final ctrl = TextEditingController(
      text: settings?.monthlyBudget?.toStringAsFixed(0) ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.monthlyBudget),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (ok == true) {
      final parsed = double.tryParse(ctrl.text.trim());
      await ref
          .read(appDatabaseProvider)
          .saveSettings(
            monthlyBudget: parsed,
            clearBudget: parsed == null || parsed <= 0,
          );
      ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
    }
  }

  Future<void> _editCustomRatesDialog(
    BuildContext context,
    AppLocalizations l10n,
    UserSetting? settings,
  ) async {
    final currCtrl = TextEditingController(text: 'USD');
    final rateCtrl = TextEditingController();
    final map = <String, double>{};
    if (settings?.customRatesJson != null &&
        settings!.customRatesJson!.isNotEmpty) {
      try {
        final decoded =
            jsonDecode(settings.customRatesJson!) as Map<String, dynamic>;
        decoded.forEach((k, v) => map[k] = (v as num).toDouble());
      } catch (_) {}
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.customRatesTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '1 <Currency> = ? ${settings?.baseCurrency ?? 'CNY'}',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: currCtrl,
              decoration: InputDecoration(labelText: l10n.currencyLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: rateCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Rate'),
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
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (ok == true) {
      final code = currCtrl.text.trim().toUpperCase();
      final val = double.tryParse(rateCtrl.text.trim());
      if (code.isNotEmpty) {
        if (val == null || val <= 0) {
          map.remove(code);
        } else {
          map[code] = val;
        }
        await ref
            .read(appDatabaseProvider)
            .saveSettings(customRatesJson: jsonEncode(map));
        ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
      }
    }
  }

  Future<void> _openCategoriesSheet(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final cats =
              sheetRef.watch(categoriesStreamProvider).asData?.value ?? [];
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.manageCategories,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.categoryLabel,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final now = DateTime.now().millisecondsSinceEpoch;
                        await sheetRef
                            .read(appDatabaseProvider)
                            .upsertCategory(
                              CategoriesCompanion.insert(
                                id: const Uuid().v4(),
                                name: name,
                                createdAtMs: now,
                                updatedAtMs: now,
                                isDirty: const Value(true),
                              ),
                            );
                        nameCtrl.clear();
                        sheetRef
                            .read(syncControllerProvider.notifier)
                            .scheduleSyncAfterMutation();
                      },
                      child: Text('+ ${l10n.addCategory}'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...cats.map(
                  (c) => ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 6,
                      backgroundColor: AppTheme.parseHexColor(c.color),
                    ),
                    title: Text(c.name),
                    trailing: IconButton(
                      icon: const Icon(CupertinoIcons.trash, size: 18),
                      onPressed: () async {
                        await sheetRef
                            .read(appDatabaseProvider)
                            .softDeleteCategory(c.id);
                        sheetRef
                            .read(syncControllerProvider.notifier)
                            .scheduleSyncAfterMutation();
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openPaymentMethodsSheet(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final pmNameCtrl = TextEditingController();
    var pmType = 'apple_balance';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Consumer(
          builder: (ctx, sheetRef, _) {
            final methods =
                sheetRef.watch(paymentMethodsStreamProvider).asData?.value ??
                [];
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l10n.managePaymentMethods,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: pmNameCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.paymentMethodLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: pmType,
                          icon: const Icon(
                            CupertinoIcons.chevron_down,
                            size: 16,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.paymentMethodTypeLabel,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'apple_balance',
                              child: Text('Apple 余额'),
                            ),
                            DropdownMenuItem(
                              value: 'voucher',
                              child: Text('代金券'),
                            ),
                            DropdownMenuItem(
                              value: 'alipay',
                              child: Text('支付宝'),
                            ),
                            DropdownMenuItem(
                              value: 'wechat',
                              child: Text('微信'),
                            ),
                            DropdownMenuItem(
                              value: 'apple_pay',
                              child: Text('Apple Pay'),
                            ),
                            DropdownMenuItem(value: 'card', child: Text('银行卡')),
                            DropdownMenuItem(
                              value: 'paypal',
                              child: Text('PayPal'),
                            ),
                            DropdownMenuItem(value: 'other', child: Text('其他')),
                          ],
                          onChanged: (v) {
                            if (v != null) setSheetState(() => pmType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final name = pmNameCtrl.text.trim();
                          if (name.isEmpty) return;
                          final now = DateTime.now().millisecondsSinceEpoch;
                          await sheetRef
                              .read(appDatabaseProvider)
                              .upsertPaymentMethod(
                                PaymentMethodsCompanion.insert(
                                  id: const Uuid().v4(),
                                  name: name,
                                  type: Value(pmType),
                                  createdAtMs: now,
                                  updatedAtMs: now,
                                  isDirty: const Value(true),
                                ),
                              );
                          pmNameCtrl.clear();
                          sheetRef
                              .read(syncControllerProvider.notifier)
                              .scheduleSyncAfterMutation();
                        },
                        child: Text('+ ${l10n.addPaymentMethod}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...methods.map(
                    (m) => ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 6,
                        backgroundColor: AppTheme.parseHexColor(m.color),
                      ),
                      title: Text(m.name),
                      subtitle: Text(m.type),
                      trailing: IconButton(
                        icon: const Icon(CupertinoIcons.trash, size: 18),
                        onPressed: () async {
                          await sheetRef
                              .read(appDatabaseProvider)
                              .softDeletePaymentMethod(m.id);
                          sheetRef
                              .read(syncControllerProvider.notifier)
                              .scheduleSyncAfterMutation();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _exportFile({
    required bool isJson,
    required AppLocalizations l10n,
  }) async {
    final db = ref.read(appDatabaseProvider);
    final content = isJson
        ? await DataTransferService.exportJson(db)
        : await DataTransferService.exportCsv(db);
    final ext = isJson ? 'json' : 'csv';
    final savedUri = await FilePicker.saveFile(
      dialogTitle: isJson ? l10n.exportJson : l10n.exportCsv,
      fileName: 'isubscribe_backup.$ext',
      bytes: Uint8List.fromList(utf8.encode(content)),
      mimeType: isJson ? 'application/json' : 'text/csv',
    );
    if (savedUri != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.actionSuccess}: $savedUri')),
      );
    }
  }

  Future<void> _importFile({
    required bool isJson,
    required AppLocalizations l10n,
  }) async {
    final ext = isJson ? 'json' : 'csv';
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [ext],
    );
    if (files.isEmpty) return;
    final picked = files.first;
    final path = picked.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    final db = ref.read(appDatabaseProvider);
    final count = isJson
        ? await DataTransferService.importJson(db, content)
        : await DataTransferService.importCsv(db, content);
    ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.actionSuccess} (${l10n.itemsCount(count)})'),
        ),
      );
    }
  }

  Future<void> _setupPinDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.setPinCode),
        content: TextField(
          controller: pinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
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
    if (ok == true && pinCtrl.text.trim().isNotEmpty) {
      await ref
          .read(securityControllerProvider.notifier)
          .setLock(enabled: true, pin: pinCtrl.text.trim());
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
