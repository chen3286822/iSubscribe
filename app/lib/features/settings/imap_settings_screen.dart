import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/nas_phase23_api.dart';
import '../../sync/sync_controller.dart';

class ImapSettingsScreen extends ConsumerStatefulWidget {
  const ImapSettingsScreen({super.key});

  @override
  ConsumerState<ImapSettingsScreen> createState() => _ImapSettingsScreenState();
}

class _ImapSettingsScreenState extends ConsumerState<ImapSettingsScreen> {
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '993');
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _mailboxCtrl = TextEditingController(text: 'INBOX');
  final _intervalCtrl = TextEditingController(text: '60');
  final _lookbackCtrl = TextEditingController(text: '30');
  final _filtersCtrl = TextEditingController();

  bool _enabled = false;
  bool _useTls = true;
  bool _hasPassword = false;
  bool _loading = true;
  bool _busy = false;
  String? _statusMsg;
  int? _lastScanAtMs;

  static const _presets = [
    ('QQ 邮箱', 'imap.qq.com', 993, true),
    ('163 邮箱', 'imap.163.com', 993, true),
    ('Gmail', 'imap.gmail.com', 993, true),
    ('Outlook', 'outlook.office365.com', 993, true),
    ('iCloud', 'imap.mail.me.com', 993, true),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _mailboxCtrl.dispose();
    _intervalCtrl.dispose();
    _lookbackCtrl.dispose();
    _filtersCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final cfg = await NasPhase23Api.getImapConfig(
        serverUrl: sync.serverUrl,
        token: sync.token,
      );
      if (mounted) {
        setState(() {
          _enabled = cfg.enabled;
          _hostCtrl.text = cfg.host;
          _portCtrl.text = cfg.port.toString();
          _userCtrl.text = cfg.username;
          _hasPassword = cfg.hasPassword;
          _useTls = cfg.useTls;
          _mailboxCtrl.text = cfg.mailbox;
          _intervalCtrl.text = cfg.scanIntervalMinutes.toString();
          _lookbackCtrl.text = cfg.lookbackDays.toString();
          _filtersCtrl.text = cfg.senderFilters.join(', ');
          _lastScanAtMs = cfg.lastScanAtMs;
          if (cfg.lastError != null && cfg.lastError!.isNotEmpty) {
            _statusMsg = cfg.lastError;
          }
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMsg = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _save(AppLocalizations l10n) async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) return;
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final filters = _filtersCtrl.text
          .split(RegExp(r'[,，]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final cfg = await NasPhase23Api.saveImapConfig(
        serverUrl: sync.serverUrl,
        token: sync.token,
        enabled: _enabled,
        host: _hostCtrl.text.trim(),
        port: int.tryParse(_portCtrl.text.trim()) ?? 993,
        username: _userCtrl.text.trim(),
        password: _passCtrl.text,
        useTls: _useTls,
        mailbox: _mailboxCtrl.text.trim().isEmpty
            ? 'INBOX'
            : _mailboxCtrl.text.trim(),
        scanIntervalMinutes: int.tryParse(_intervalCtrl.text.trim()) ?? 60,
        lookbackDays: int.tryParse(_lookbackCtrl.text.trim()) ?? 30,
        senderFilters: filters,
      );
      if (mounted) {
        setState(() {
          _hasPassword = cfg.hasPassword;
          _passCtrl.clear();
          _busy = false;
          _statusMsg = l10n.actionSuccess;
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
  }

  Future<void> _scanNow(AppLocalizations l10n) async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) return;
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final (scanned, created) = await NasPhase23Api.triggerImapScan(
        serverUrl: sync.serverUrl,
        token: sync.token,
      );
      ref.invalidate(pendingDraftCountProvider);
      if (mounted) {
        setState(() {
          _busy = false;
          _lastScanAtMs = DateTime.now().millisecondsSinceEpoch;
          _statusMsg = l10n.imapScanResult(scanned, created);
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
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sync = ref.watch(syncControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.imapScannerTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          if (sync.isNasConnected)
            TextButton(
              onPressed: () => context.push('/subscriptions/drafts'),
              child: Text(l10n.draftInboxTitle),
            ),
        ],
      ),
      body: !sync.isNasConnected
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  margin: const EdgeInsets.all(20),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.mail,
                          size: 44,
                          color: AppTheme.appleBlue,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.nasRequiredNotice,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => context.go('/settings'),
                          child: Text(l10n.goToSettings),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : ResponsivePageBody(
                  maxWidth: 880,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(l10n.imapEnableLabel),
                              value: _enabled,
                              onChanged: (v) => setState(() => _enabled = v),
                            ),
                            const Divider(),
                            Text(
                              l10n.imapPresetsLabel,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _presets.map((p) {
                                return ActionChip(
                                  label: Text(p.$1),
                                  onPressed: () {
                                    setState(() {
                                      _hostCtrl.text = p.$2;
                                      _portCtrl.text = p.$3.toString();
                                      _useTls = p.$4;
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: TextField(
                                    controller: _hostCtrl,
                                    decoration: InputDecoration(
                                      labelText: l10n.imapHostLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _portCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.imapPortLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(l10n.imapTlsLabel),
                              value: _useTls,
                              onChanged: (v) => setState(() => _useTls = v),
                            ),
                            TextField(
                              controller: _userCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.imapUsernameLabel,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _passCtrl,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: l10n.imapPasswordLabel,
                                hintText: _hasPassword
                                    ? l10n.imapPasswordKeepHint
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _mailboxCtrl,
                                    decoration: InputDecoration(
                                      labelText: l10n.imapMailboxLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _intervalCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.imapIntervalLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _lookbackCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.imapLookbackLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _filtersCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.imapFiltersLabel,
                                hintText: l10n.imapFiltersHint,
                              ),
                            ),
                            if (_lastScanAtMs != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                l10n.imapLastScanLabel(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    _lastScanAtMs!,
                                  ).toLocal().toString().substring(0, 16),
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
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
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed:
                                      _busy ? null : () => _scanNow(l10n),
                                  icon: const Icon(
                                    CupertinoIcons.refresh,
                                    size: 16,
                                  ),
                                  label: Text(l10n.imapScanNow),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed:
                                        _busy ? null : () => _save(l10n),
                                    child: Text(l10n.imapSaveConfig),
                                  ),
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
