import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/currency_converter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/nas_phase23_api.dart';
import '../../sync/sync_controller.dart';

class DraftInboxScreen extends ConsumerStatefulWidget {
  const DraftInboxScreen({super.key});

  @override
  ConsumerState<DraftInboxScreen> createState() => _DraftInboxScreenState();
}

class _DraftInboxScreenState extends ConsumerState<DraftInboxScreen> {
  bool _loading = true;
  bool _scanning = false;
  String? _statusMsg;
  List<SubscriptionDraftModel> _drafts = const [];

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
      final list = await NasPhase23Api.listDrafts(
        serverUrl: sync.serverUrl,
        token: sync.token,
        status: 'pending',
      );
      if (mounted) {
        setState(() {
          _drafts = list;
          _loading = false;
        });
      }
      ref.invalidate(pendingDraftCountProvider);
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMsg = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _scanNow(AppLocalizations l10n) async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) return;
    setState(() {
      _scanning = true;
      _statusMsg = null;
    });
    try {
      final (scanned, created) = await NasPhase23Api.triggerImapScan(
        serverUrl: sync.serverUrl,
        token: sync.token,
      );
      if (mounted) {
        setState(() {
          _scanning = false;
          _statusMsg = l10n.imapScanResult(scanned, created);
        });
      }
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanning = false;
          _statusMsg = e.toString();
        });
      }
    }
  }

  Future<void> _dismiss(String id) async {
    final sync = ref.read(syncControllerProvider);
    if (!sync.isNasConnected) return;
    try {
      await NasPhase23Api.dismissDraft(
        serverUrl: sync.serverUrl,
        token: sync.token,
        id: id,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = e.toString());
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
          l10n.draftInboxTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        actions: [
          if (sync.isNasConnected) ...[
            IconButton(
              tooltip: l10n.imapScannerTitle,
              icon: const Icon(CupertinoIcons.gear),
              onPressed: () => context.push('/settings/imap'),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: _scanning ? null : () => _scanNow(l10n),
                icon: _scanning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(CupertinoIcons.refresh, size: 16),
                label: Text(l10n.imapScanNow),
              ),
            ),
          ],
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
                          CupertinoIcons.tray,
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
          : RefreshIndicator(
              onRefresh: _load,
              child: ResponsivePageBody(
                maxWidth: 1200,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    if (_statusMsg != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _statusMsg!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.appleBlue,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_drafts.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              const Icon(
                                CupertinoIcons.tray,
                                size: 44,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.draftInboxEmpty,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                l10n.draftInboxEmptyDesc,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: () =>
                                    context.push('/settings/imap'),
                                child: Text(l10n.imapScannerTitle),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ResponsiveCardGrid(
                        minCardWidth: 420,
                        maxColumns: 2,
                        spacing: 12,
                        runSpacing: 12,
                        itemCount: _drafts.length,
                        itemBuilder: (context, index) {
                          final d = _drafts[index];
                          final sym =
                              CurrencyConverter.symbolFor(d.suggestedCurrency);
                          final pct = (d.confidence * 100).round();
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          d.suggestedName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$sym${d.suggestedPrice.toStringAsFixed(2)} ${d.suggestedCurrency}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.appleBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${l10n.draftSubject}: ${d.subject}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${l10n.draftSourceSender}: ${d.sender} · ${d.receivedDate}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                  if (d.snippet.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      d.snippet,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.appleBlue
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          l10n.aiConfidenceLabel(pct),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.appleBlue,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton(
                                        onPressed: () => _dismiss(d.id),
                                        child: Text(l10n.draftDismiss),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        onPressed: () async {
                                          await context.push(
                                            '/subscriptions/new',
                                            extra: d.toPrefill(),
                                          );
                                          if (mounted) await _load();
                                        },
                                        child: Text(l10n.draftReviewImport),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
