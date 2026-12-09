import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sync/duplicate_review_controller.dart';
import '../../core/presets/preset_source_service.dart';
import 'duplicate_review_dialog.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widget/widget_snapshot_service.dart';
import '../../l10n/app_localizations.dart';
import '../../sync/sync_controller.dart';
import '../../sync/sync_provider.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _pinController = TextEditingController();
  String? _pinError;
  bool _reviewOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final db = ref.read(appDatabaseProvider);
      WidgetSnapshotService.syncFromDatabase(db);
      _autoRefreshPresets();
    });
  }

  /// 启动时后台静默更新远程预设模板，完成后弹出短暂 toast。
  Future<void> _autoRefreshPresets() async {
    try {
      final sources = await PresetSourceService.loadSources();
      final hasRemote = sources.any(
        (s) =>
            s.enabled && s.type == PresetSourceType.remoteUrl && s.url != null,
      );
      if (!hasRemote) return;
      final res = await ref
          .read(presetCatalogProvider.notifier)
          .refreshAllRemoteSources();
      if (!mounted || res.okCount <= 0) return;
      final l10n = AppLocalizations.of(context);
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.presetSourcesAutoUpdated),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _openDuplicateReview() {
    if (_reviewOpen || !mounted) return;
    final review = ref.read(duplicateReviewProvider);
    if (!review.shouldPrompt || review.groups.isEmpty) return;
    if (ref.read(securityControllerProvider).isLocked) return;
    _reviewOpen = true;
    ref.read(duplicateReviewProvider.notifier).markPromptShown();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const DuplicateReviewDialog(),
    ).whenComplete(() {
      _reviewOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final security = ref.watch(securityControllerProvider);
    final syncState = ref.watch(syncControllerProvider);
    ref.listen(duplicateReviewProvider, (prev, next) {
      final opened = next.shouldPrompt && !(prev?.shouldPrompt ?? false);
      if (!opened || security.isLocked) return;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openDuplicateReview(),
      );
    });

    if (security.isLocked) {
      return _buildLockScreen(context, l10n, security);
    }

    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 720;

    final destinations = [
      (l10n.navDashboard, CupertinoIcons.house, CupertinoIcons.house_fill),
      (
        l10n.navSubscriptions,
        CupertinoIcons.layers,
        CupertinoIcons.layers_fill,
      ),
      (
        l10n.navCalendar,
        CupertinoIcons.calendar,
        CupertinoIcons.calendar_today,
      ),
      (
        l10n.navAnalytics,
        CupertinoIcons.chart_bar,
        CupertinoIcons.chart_bar_fill,
      ),
      (l10n.navSettings, CupertinoIcons.gear, CupertinoIcons.gear_solid),
    ];

    if (isDesktop) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final sidebarBg = isDark
          ? const Color(0xFF141416)
          : const Color(0xFFF0F0F5);
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 224,
              decoration: BoxDecoration(
                color: sidebarBg,
                border: Border(
                  right: BorderSide(
                    color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                    width: 0.7,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppTheme.appleBlue,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              CupertinoIcons.cloud_fill,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.appTitle,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: destinations.length,
                        itemBuilder: (context, index) {
                          final item = destinations[index];
                          final selected =
                              widget.navigationShell.currentIndex == index;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Material(
                              color: selected
                                  ? AppTheme.appleBlue.withValues(alpha: 0.14)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () =>
                                    widget.navigationShell.goBranch(index),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        selected ? item.$3 : item.$2,
                                        size: 20,
                                        color: selected
                                            ? AppTheme.appleBlue
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          item.$1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: selected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: selected
                                                ? AppTheme.appleBlue
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: _SyncStatusPill(syncState: syncState),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: widget.navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: widget.navigationShell.goBranch,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final item in destinations)
            NavigationDestination(
              icon: Icon(item.$2),
              selectedIcon: Icon(item.$3),
              label: item.$1,
            ),
        ],
      ),
    );
  }

  Widget _buildLockScreen(
    BuildContext context,
    AppLocalizations l10n,
    SecurityState security,
  ) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    CupertinoIcons.lock_shield_fill,
                    size: 48,
                    color: AppTheme.appleBlue,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.enterPinToUnlock,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'PIN',
                      errorText: _pinError,
                    ),
                    onSubmitted: (_) => _tryUnlock(l10n),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _tryUnlock(l10n),
                      child: Text(l10n.unlockButton),
                    ),
                  ),
                  if (security.biometricsAvailable) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => ref
                          .read(securityControllerProvider.notifier)
                          .authenticateWithBiometrics(
                            l10n.unlockWithBiometrics,
                          ),
                      icon: const Icon(Icons.fingerprint),
                      label: Text(l10n.unlockWithBiometrics),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _tryUnlock(AppLocalizations l10n) {
    final ok = ref
        .read(securityControllerProvider.notifier)
        .verifyPin(_pinController.text);
    if (!ok) {
      setState(() => _pinError = l10n.wrongPin);
    } else {
      setState(() => _pinError = null);
      _pinController.clear();
    }
  }
}

class _SyncStatusPill extends ConsumerWidget {
  const _SyncStatusPill({required this.syncState});

  final SyncState syncState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Color dotColor;
    String label;
    if (syncState.mode == SyncMode.localOnly) {
      dotColor = Colors.grey;
      label = l10n.syncOfflineBadge;
    } else if (syncState.status == SyncRunStatus.syncing) {
      dotColor = AppTheme.appleBlue;
      label = l10n.syncingBadge;
    } else if (syncState.status == SyncRunStatus.error) {
      dotColor = AppTheme.appleRed;
      label = l10n.syncErrorBadge;
    } else if (syncState.isWebdavConnected) {
      dotColor = AppTheme.appleGreen;
      label = l10n.webdavSyncedBadge;
    } else {
      dotColor = AppTheme.appleGreen;
      label = l10n.syncConnectedBadge;
    }

    final shortTime = syncState.lastSyncAtMs != null
        ? (() {
            final dt = DateTime.fromMillisecondsSinceEpoch(
              syncState.lastSyncAtMs!,
            );
            return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
          })()
        : null;
    final subLine = syncState.isNasConnected
        ? 'v${syncState.lastSyncVersion}${shortTime != null ? ' · $shortTime' : ''}'
        : (syncState.isWebdavConnected && shortTime != null ? shortTime : null);

    return Tooltip(
      message:
          syncState.lastMessage ??
          (subLine != null ? '$label ($subLine)' : label),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: syncState.isSyncConnected
            ? () async {
                final res = await ref
                    .read(syncControllerProvider.notifier)
                    .syncNow();
                if (!context.mounted) return;
                final msg = res.success
                    ? (syncState.isNasConnected
                          ? '${l10n.syncConnectedBadge} · v${res.serverVersion ?? syncState.lastSyncVersion} (↑${res.pushedCount} ↓${res.pulledCount})'
                          : '${l10n.webdavSyncedBadge} (↑${res.pushedCount} ↓${res.pulledCount})')
                    : (res.message ?? l10n.syncErrorBadge);
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(msg)));
              }
            : () => context.go('/settings'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: dotColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subLine != null)
                      Text(
                        subLine,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (syncState.isSyncConnected)
                const Icon(CupertinoIcons.refresh, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}
