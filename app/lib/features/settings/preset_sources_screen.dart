import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/presets/preset_pack.dart';
import '../../core/presets/preset_source_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';

class PresetSourcesScreen extends ConsumerStatefulWidget {
  const PresetSourcesScreen({super.key});

  @override
  ConsumerState<PresetSourcesScreen> createState() =>
      _PresetSourcesScreenState();
}

class _PresetSourcesScreenState extends ConsumerState<PresetSourcesScreen> {
  bool _busy = false;
  bool _refreshingAll = false;
  String? _refreshingId;

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _showAddUrlDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final urlCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    String? errorText;
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.presetSourcesAddUrl),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: urlCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.presetSourcesUrlLabel,
                    hintText: l10n.presetSourcesUrlHint,
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.presetSourcesUrlHelper,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.presetSourcesNameOptional,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton.icon(
              onPressed: submitting
                  ? null
                  : () async {
                      setDialogState(() {
                        submitting = true;
                        errorText = null;
                      });
                      try {
                        await ref
                            .read(presetCatalogProvider.notifier)
                            .addRemoteSource(
                              url: urlCtrl.text,
                              customName: nameCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.actionSuccess)),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          submitting = false;
                          errorText = e.toString();
                        });
                      }
                    },
              icon: submitting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(CupertinoIcons.cloud_download, size: 16),
              label: Text(l10n.confirm),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importLocalFile(AppLocalizations l10n) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['yaml', 'yml', 'json'],
    );
    if (files.isEmpty) return;

    final picked = files.first;
    final path = picked.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    if (content.trim().isEmpty) return;

    setState(() => _busy = true);
    try {
      final count = await ref
          .read(presetCatalogProvider.notifier)
          .importLocalContent(
            content: content,
            fileName: picked.name,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.presetSourcesImportSuccess(count))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportSampleYaml(AppLocalizations l10n) async {
    final sample = PresetPackParser.sampleYamlTemplate();
    try {
      final saved = await FilePicker.saveFile(
        dialogTitle: l10n.presetSourcesExportSample,
        fileName: 'isubscribe_presets_sample.yaml',
        bytes: Uint8List.fromList(utf8.encode(sample)),
        mimeType: 'text/yaml',
      );
      if (saved != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.presetSourcesExportSaved}: $saved')),
        );
        return;
      }
    } catch (_) {}

    await Clipboard.setData(ClipboardData(text: sample));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.presetSourcesCopiedSample)),
      );
    }
  }

  Future<void> _refreshAll(AppLocalizations l10n) async {
    setState(() {
      _busy = true;
      _refreshingAll = true;
    });
    try {
      final res = await ref
          .read(presetCatalogProvider.notifier)
          .refreshAllRemoteSources();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.presetSourcesRefreshResult(res.okCount, res.failedCount),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _refreshingAll = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteSource(
    BuildContext context,
    AppLocalizations l10n,
    PresetSource source,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.presetSourcesDeleteConfirm(source.name)),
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
    if (ok == true) {
      await ref.read(presetCatalogProvider.notifier).removeSource(source.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(presetCatalogProvider);
    final hasRemote =
        catalog.sources.any((s) => s.type == PresetSourceType.remoteUrl);
    final externalDelta =
        catalog.externalAddedCount + catalog.externalUpdatedCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.presetSourcesTitle),
      ),
      body: ResponsivePageBody(
        maxWidth: 880,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.appleBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            CupertinoIcons.layers_alt_fill,
                            color: AppTheme.appleBlue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.presetSourcesTotalSummary(
                                  catalog.presets.length,
                                  catalog.builtInCount,
                                  externalDelta,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.presetSourcesDesc,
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
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _showAddUrlDialog(context, l10n),
                          icon: const Icon(CupertinoIcons.link, size: 16),
                          label: Text(l10n.presetSourcesAddUrl),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _busy ? null : () => _importLocalFile(l10n),
                          icon: const Icon(
                            CupertinoIcons.tray_arrow_down,
                            size: 16,
                          ),
                          label: Text(l10n.presetSourcesImportFile),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _busy ? null : () => _exportSampleYaml(l10n),
                          icon: const Icon(CupertinoIcons.doc_text, size: 16),
                          label: Text(l10n.presetSourcesExportSample),
                        ),
                        if (hasRemote)
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _refreshAll(l10n),
                            icon: _refreshingAll
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(CupertinoIcons.refresh, size: 16),
                            label: Text(
                              _refreshingAll
                                  ? l10n.presetSourcesRefreshing
                                  : l10n.presetSourcesRefreshAll,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(
                  CupertinoIcons.checkmark_shield_fill,
                  color: AppTheme.appleGreen,
                ),
                title: Text(
                  l10n.presetSourcesBuiltInTitle,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.presetSourcesBuiltInDesc,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  l10n.presetSourcesCountBadge(catalog.builtInCount),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (catalog.sources.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.cloud_download,
                        size: 36,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.presetSourcesEmpty,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.presetSourcesEmptyDesc,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final source in catalog.sources) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    source.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (source.type ==
                                                  PresetSourceType.remoteUrl
                                              ? AppTheme.appleBlue
                                              : AppTheme.appleOrange)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      source.type == PresetSourceType.remoteUrl
                                          ? l10n.presetSourcesTypeRemote
                                          : l10n.presetSourcesTypeLocal,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: source.type ==
                                                PresetSourceType.remoteUrl
                                            ? AppTheme.appleBlue
                                            : AppTheme.appleOrange,
                                      ),
                                    ),
                                  ),
                                  if (source.version != null &&
                                      source.version!.isNotEmpty)
                                    Text(
                                      'v${source.version}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Switch(
                              value: source.enabled,
                              onChanged: (v) => ref
                                  .read(presetCatalogProvider.notifier)
                                  .toggleSource(source.id, v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              l10n.presetSourcesCountBadge(source.presetCount),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (source.lastUpdatedMs != null)
                              Text(
                                _formatTime(source.lastUpdatedMs!),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        if (source.description != null &&
                            source.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            source.description!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (source.url != null && source.url!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  source.url!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: l10n.copyLink,
                                icon: const Icon(
                                  CupertinoIcons.doc_on_doc,
                                  size: 15,
                                ),
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: source.url!),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.copiedToClipboard),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                        if (source.lastError != null &&
                            source.lastError!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            source.lastError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.appleRed,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (source.type == PresetSourceType.remoteUrl)
                              IconButton(
                                tooltip: l10n.refreshRates,
                                icon: _refreshingId == source.id
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        CupertinoIcons.refresh,
                                        size: 18,
                                      ),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        setState(() {
                                          _busy = true;
                                          _refreshingId = source.id;
                                        });
                                        try {
                                          await ref
                                              .read(
                                                presetCatalogProvider.notifier,
                                              )
                                              .refreshSource(source.id);
                                        } finally {
                                          if (mounted) {
                                            setState(() {
                                              _busy = false;
                                              _refreshingId = null;
                                            });
                                          }
                                        }
                                      },
                              ),
                            IconButton(
                              tooltip: l10n.delete,
                              icon: const Icon(
                                CupertinoIcons.trash,
                                size: 18,
                                color: AppTheme.appleRed,
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _confirmDeleteSource(
                                        context,
                                        l10n,
                                        source,
                                      ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
