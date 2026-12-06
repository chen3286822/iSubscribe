import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ai/ai_bill_parser.dart';
import '../../core/ai/ai_config.dart';
import '../../core/domain/currency_converter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand_icon_helper.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';

class AiImportScreen extends ConsumerStatefulWidget {
  const AiImportScreen({super.key});

  @override
  ConsumerState<AiImportScreen> createState() => _AiImportScreenState();
}

class _AiImportScreenState extends ConsumerState<AiImportScreen> {
  final _textCtrl = TextEditingController();
  bool _imageMode = false;
  Uint8List? _imageBytes;
  String? _imageName;
  String _imageMime = 'image/png';
  bool _analyzing = false;
  String? _error;
  ParsedSubscriptionDraft? _result;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final files = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (files.isEmpty) return;
    final picked = files.first;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) return;
    final ext = (picked.extension ?? '').toLowerCase();
    final mime = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/png',
    };
    if (mounted) {
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name;
        _imageMime = mime;
        _error = null;
      });
    }
  }

  Future<void> _analyze() async {
    final config = ref.read(aiConfigProvider);
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final parsed = await AiBillParser.parse(
        config: config,
        rawText: _textCtrl.text,
        imageBytes: _imageMode ? _imageBytes : null,
        imageMimeType: _imageMime,
      );
      if (mounted) {
        setState(() {
          _result = parsed;
          _analyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _analyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aiConfig = ref.watch(aiConfigProvider);
    final canAnalyze = !_analyzing &&
        (_imageMode ? _imageBytes != null : _textCtrl.text.trim().isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.aiImportTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: l10n.aiConfigTitle,
            icon: const Icon(CupertinoIcons.slider_horizontal_3),
            onPressed: () => context.push('/settings/ai'),
          ),
        ],
      ),
      body: ResponsivePageBody(
        maxWidth: 880,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
          // AI Status Pill
          Card(
            child: ListTile(
              leading: Icon(
                aiConfig.isConfigured
                    ? CupertinoIcons.sparkles
                    : CupertinoIcons.bolt_horizontal_circle,
                color: aiConfig.isConfigured
                    ? AppTheme.appleGreen
                    : AppTheme.appleOrange,
              ),
              title: Text(
                aiConfig.isConfigured
                    ? '${l10n.aiModeBadgeModel}: ${aiConfig.model}'
                    : l10n.aiOfflineFallbackHint,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              subtitle: aiConfig.isConfigured
                  ? Text(
                      aiConfig.normalizedBaseUrl,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    )
                  : Text(
                      l10n.aiNotConfiguredHint,
                      style: const TextStyle(fontSize: 12),
                    ),
              trailing: TextButton(
                onPressed: () => context.push('/settings/ai'),
                child: Text(l10n.navSettings),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Input Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(CupertinoIcons.doc_text, size: 16),
                        label: Text(l10n.aiInputTextTab),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(CupertinoIcons.photo, size: 16),
                        label: Text(l10n.aiInputImageTab),
                      ),
                    ],
                    selected: {_imageMode},
                    onSelectionChanged: (v) =>
                        setState(() => _imageMode = v.first),
                  ),
                  const SizedBox(height: 14),
                  if (_imageMode) ...[
                    if (_imageBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 260),
                          child: Image.memory(_imageBytes!, fit: BoxFit.contain),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_imageName != null)
                        Text(
                          _imageName!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(CupertinoIcons.photo_on_rectangle),
                      label: Text(
                        _imageBytes == null
                            ? l10n.aiPickImageButton
                            : l10n.aiChangeImageButton,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _textCtrl,
                    minLines: _imageMode ? 2 : 5,
                    maxLines: _imageMode ? 4 : 9,
                    decoration: InputDecoration(
                      hintText: l10n.aiPasteTextHint,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: canAnalyze ? _analyze : null,
                    icon: _analyzing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(CupertinoIcons.sparkles, size: 18),
                    label: Text(
                      _analyzing ? l10n.aiAnalyzing : l10n.aiAnalyzeButton,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppTheme.appleRed,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (_result != null) ...[
            const SizedBox(height: 14),
            _ResultPreviewCard(
              draft: _result!,
              l10n: l10n,
              onApply: () {
                context.pushReplacement(
                  '/subscriptions/new',
                  extra: _result!.toPrefill(),
                );
              },
            ),
          ],
        ],
        ),
      ),
    );
  }
}

class _ResultPreviewCard extends StatelessWidget {
  const _ResultPreviewCard({
    required this.draft,
    required this.l10n,
    required this.onApply,
  });

  final ParsedSubscriptionDraft draft;
  final AppLocalizations l10n;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final sym = CurrencyConverter.symbolFor(draft.currency);
    final pct = (draft.confidence * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  l10n.aiResultTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.appleBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${draft.usedAi ? l10n.aiModeBadgeModel : l10n.aiModeBadgeLocal} · ${l10n.aiConfidenceLabel(pct)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.appleBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                BrandSquircle(
                  iconName: draft.iconName,
                  brandColorHex: draft.brandColor,
                  serviceUrl: draft.url,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$sym${draft.price.toStringAsFixed(2)} ${draft.currency} · ${draft.billingCycleCount} ${draft.billingCycleUnit}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (draft.nextBillingDate != null) ...[
              const SizedBox(height: 10),
              Text(
                '${l10n.nextBillingDateLabel}: ${draft.nextBillingDate}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onApply,
              icon: const Icon(CupertinoIcons.checkmark_circle, size: 18),
              label: Text(l10n.aiApplyToForm),
            ),
          ],
        ),
      ),
    );
  }
}
