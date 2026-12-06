import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/nas_phase23_api.dart';
import '../../sync/sync_controller.dart';

class NotifierSettingsScreen extends ConsumerStatefulWidget {
  const NotifierSettingsScreen({super.key});

  @override
  ConsumerState<NotifierSettingsScreen> createState() =>
      _NotifierSettingsScreenState();
}

class _NotifierSettingsScreenState
    extends ConsumerState<NotifierSettingsScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _statusMsg;
  List<NotifierChannel> _channels = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final list = await NasPhase23Api.listNotifiers(
        serverUrl: sync.serverUrl,
        token: sync.token,
      );
      if (mounted) {
        setState(() {
          _channels = list;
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

  Future<void> _testChannel(NotifierChannel ch, AppLocalizations l10n) async {
    final sync = ref.read(syncControllerProvider);
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await NasPhase23Api.testNotifier(
        serverUrl: sync.serverUrl,
        token: sync.token,
        id: ch.id,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.testPushSuccess)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendMonthlySummary(AppLocalizations l10n) async {
    final sync = ref.read(syncControllerProvider);
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final sent = await NasPhase23Api.sendMonthlySummary(
        serverUrl: sync.serverUrl,
        token: sync.token,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.monthlySummarySent(sent))),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteChannel(NotifierChannel ch) async {
    final sync = ref.read(syncControllerProvider);
    try {
      await NasPhase23Api.deleteNotifier(
        serverUrl: sync.serverUrl,
        token: sync.token,
        id: ch.id,
      );
      await _load();
    } catch (e) {
      if (mounted) setState(() => _statusMsg = e.toString());
    }
  }

  Future<void> _openEditor(
    BuildContext context,
    AppLocalizations l10n, {
    NotifierChannel? existing,
  }) async {
    final sync = ref.read(syncControllerProvider);
    var chType = existing?.type ?? 'bark';
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var enabled = existing?.enabled ?? true;
    var monthlyEnabled = existing?.monthlySummaryEnabled ?? true;

    final cfg = existing?.config ?? {};
    final barkUrlCtrl = TextEditingController(
      text: (cfg['server_url'] as String?) ?? 'https://api.day.app',
    );
    final barkKeyCtrl = TextEditingController(
      text: (cfg['device_key'] as String?) ?? '',
    );
    final barkGroupCtrl = TextEditingController(
      text: (cfg['group'] as String?) ?? 'iSubscribe',
    );

    var webhookPreset = (cfg['preset'] as String?) ?? 'feishu';
    final webhookUrlCtrl = TextEditingController(
      text: (cfg['url'] as String?) ?? '',
    );
    final webhookSecretCtrl = TextEditingController();
    final telegramChatCtrl = TextEditingController(
      text: (cfg['chat_id'] as String?) ?? '',
    );

    final smtpHostCtrl = TextEditingController(
      text: (cfg['host'] as String?) ?? '',
    );
    final smtpPortCtrl = TextEditingController(
      text: ((cfg['port'] as num?)?.toInt() ?? 465).toString(),
    );
    final smtpUserCtrl = TextEditingController(
      text: (cfg['username'] as String?) ?? '',
    );
    final smtpPassCtrl = TextEditingController();
    final smtpFromCtrl = TextEditingController(
      text: (cfg['from'] as String?) ?? '',
    );
    final smtpToCtrl = TextEditingController(
      text: (cfg['to'] as String?) ?? '',
    );
    var smtpTls = (cfg['use_tls'] as bool?) ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(
              existing == null
                  ? l10n.addNotifierChannel
                  : l10n.editNotifierChannel,
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: chType,
                      decoration: InputDecoration(
                        labelText: l10n.notifierTypeLabel,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'bark', child: Text('Bark')),
                        DropdownMenuItem(
                          value: 'webhook',
                          child: Text('Webhook (飞书/企业微信/Telegram/Discord/ntfy)'),
                        ),
                        DropdownMenuItem(value: 'smtp', child: Text('SMTP Email')),
                      ],
                      onChanged: existing != null
                          ? null
                          : (v) {
                              if (v != null) {
                                setDialogState(() => chType = v);
                              }
                            },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.notifierNameLabel,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (chType == 'bark') ...[
                      TextField(
                        controller: barkUrlCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.barkServerUrlLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: barkKeyCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.barkDeviceKeyLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: barkGroupCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.barkGroupLabel,
                        ),
                      ),
                    ] else if (chType == 'webhook') ...[
                      DropdownButtonFormField<String>(
                        initialValue: webhookPreset,
                        decoration: InputDecoration(
                          labelText: l10n.webhookPresetLabel,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'feishu', child: Text('Feishu / Lark')),
                          DropdownMenuItem(value: 'wecom', child: Text('WeCom / 企业微信')),
                          DropdownMenuItem(value: 'telegram', child: Text('Telegram Bot')),
                          DropdownMenuItem(value: 'discord', child: Text('Discord')),
                          DropdownMenuItem(value: 'ntfy', child: Text('ntfy')),
                          DropdownMenuItem(value: 'generic', child: Text('Generic JSON')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => webhookPreset = v);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: webhookUrlCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.webhookUrlLabel,
                        ),
                      ),
                      if (webhookPreset == 'telegram') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: telegramChatCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.telegramChatIdLabel,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: webhookSecretCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.webhookSecretLabel,
                          hintText: (existing?.hasSecret ?? false)
                              ? l10n.smtpPasswordKeepHint
                              : null,
                        ),
                      ),
                    ] else if (chType == 'smtp') ...[
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: smtpHostCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.smtpHostLabel,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: smtpPortCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.smtpPortLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: smtpUserCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.smtpUsernameLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: smtpPassCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.smtpPasswordLabel,
                          hintText: (existing?.hasSecret ?? false)
                              ? l10n.smtpPasswordKeepHint
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: smtpFromCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.smtpFromLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: smtpToCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.smtpToLabel,
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.smtpUseTlsLabel),
                        value: smtpTls,
                        onChanged: (v) => setDialogState(() => smtpTls = v),
                      ),
                    ],
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.notifierEnabledLabel),
                      value: enabled,
                      onChanged: (v) => setDialogState(() => enabled = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.monthlySummaryEnabledLabel),
                      value: monthlyEnabled,
                      onChanged: (v) =>
                          setDialogState(() => monthlyEnabled = v),
                    ),
                  ],
                ),
              ),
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
          );
        },
      ),
    );

    if (saved != true) return;

    Map<String, dynamic> outConfig;
    if (chType == 'bark') {
      outConfig = {
        'server_url': barkUrlCtrl.text.trim(),
        'device_key': barkKeyCtrl.text.trim(),
        'group': barkGroupCtrl.text.trim(),
      };
    } else if (chType == 'webhook') {
      outConfig = {
        'preset': webhookPreset,
        'url': webhookUrlCtrl.text.trim(),
        'chat_id': telegramChatCtrl.text.trim(),
        'secret': webhookSecretCtrl.text.trim(),
      };
    } else {
      outConfig = {
        'host': smtpHostCtrl.text.trim(),
        'port': int.tryParse(smtpPortCtrl.text.trim()) ?? 465,
        'username': smtpUserCtrl.text.trim(),
        'password': smtpPassCtrl.text,
        'from': smtpFromCtrl.text.trim(),
        'to': smtpToCtrl.text.trim(),
        'use_tls': smtpTls,
      };
    }

    try {
      if (existing == null) {
        await NasPhase23Api.createNotifier(
          serverUrl: sync.serverUrl,
          token: sync.token,
          type: chType,
          name: nameCtrl.text.trim(),
          enabled: enabled,
          monthlySummaryEnabled: monthlyEnabled,
          config: outConfig,
        );
      } else {
        await NasPhase23Api.updateNotifier(
          serverUrl: sync.serverUrl,
          token: sync.token,
          id: existing.id,
          type: chType,
          name: nameCtrl.text.trim(),
          enabled: enabled,
          monthlySummaryEnabled: monthlyEnabled,
          config: outConfig,
        );
      }
      await _load();
    } catch (e) {
      if (mounted) setState(() => _statusMsg = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sync = ref.watch(syncControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.nasNotifiersTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          if (sync.isNasConnected)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed:
                    _busy ? null : () => _openEditor(context, l10n),
                icon: const Icon(CupertinoIcons.add, size: 16),
                label: Text(l10n.addNotifierChannel),
              ),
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
                          CupertinoIcons.bell_circle,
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
          : ResponsivePageBody(
              maxWidth: 880,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                children: [
                if (_channels.isNotEmpty) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        CupertinoIcons.paperplane,
                        color: AppTheme.appleBlue,
                      ),
                      title: Text(l10n.sendMonthlySummaryNow),
                      trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                      onTap: _busy ? null : () => _sendMonthlySummary(l10n),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_statusMsg != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _statusMsg!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.appleRed,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_channels.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const Icon(
                            CupertinoIcons.bell_slash,
                            size: 42,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 10),
                          Text(l10n.noNotifiersYet),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => _openEditor(context, l10n),
                            child: Text(l10n.addNotifierChannel),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._channels.map(
                    (ch) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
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
                                      color: (ch.enabled
                                              ? AppTheme.appleGreen
                                              : Colors.grey)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      ch.type.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: ch.enabled
                                            ? AppTheme.appleGreen
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      ch.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(CupertinoIcons.pencil, size: 18),
                                    onPressed: () => _openEditor(
                                      context,
                                      l10n,
                                      existing: ch,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      CupertinoIcons.trash,
                                      size: 18,
                                      color: AppTheme.appleRed,
                                    ),
                                    onPressed: () => _deleteChannel(ch),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _testChannel(ch, l10n),
                                    icon: const Icon(
                                      CupertinoIcons.paperplane,
                                      size: 15,
                                    ),
                                    label: Text(l10n.testPushButton),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              ),
            ),
    );
  }
}
