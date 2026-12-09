import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../sync/sync_controller.dart';
import '../database/app_database.dart';
import '../notifications/notification_service.dart';
import '../widget/widget_snapshot_service.dart';
import 'duplicate_subscriptions.dart';
import 'duplicate_sync_hook.dart';

class DuplicateReviewGroup {
  const DuplicateReviewGroup(this.items);

  final List<Subscription> items;
}

class DuplicateReviewState {
  const DuplicateReviewState({
    this.groups = const [],
    this.shouldPrompt = false,
    this.busy = false,
  });

  final List<DuplicateReviewGroup> groups;
  final bool shouldPrompt;
  final bool busy;

  DuplicateReviewState copyWith({
    List<DuplicateReviewGroup>? groups,
    bool? shouldPrompt,
    bool? busy,
  }) {
    return DuplicateReviewState(
      groups: groups ?? this.groups,
      shouldPrompt: shouldPrompt ?? this.shouldPrompt,
      busy: busy ?? this.busy,
    );
  }
}

class DuplicateReviewController extends Notifier<DuplicateReviewState> {
  static const _ignoredKey = 'duplicate_subscription_ignored_pairs';

  DuplicateReviewController() {
    _boundScan = _reloadPrompt;
  }

  late final Future<void> Function() _boundScan;

  @override
  DuplicateReviewState build() {
    duplicateSyncScan = _boundScan;
    ref.onDispose(() {
      if (identical(duplicateSyncScan, _boundScan)) {
        duplicateSyncScan = null;
      }
    });
    return const DuplicateReviewState();
  }

  void markPromptShown() {
    if (!state.shouldPrompt) return;
    state = state.copyWith(shouldPrompt: false);
  }

  Future<void> mergeKeeping(String keepId, List<String> dropIds) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final db = ref.read(appDatabaseProvider);
    await db.mergeSubscriptions(keepId: keepId, dropIds: dropIds);
    await _publishLocalChanges(db);
    await _reload(prompt: false);
  }

  Future<void> deleteOne(String id) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final db = ref.read(appDatabaseProvider);
    await db.softDeleteSubscription(id);
    await _publishLocalChanges(db);
    await _reload(prompt: false);
  }

  Future<void> keepGroup(DuplicateReviewGroup group) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final prefs = await SharedPreferences.getInstance();
    final ignored = _readIgnored(prefs);
    final ids = group.items.map((item) => item.id).toList();
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        ignored.add(DuplicateSubscriptions.pairKey(ids[i], ids[j]));
      }
    }
    await prefs.setStringList(_ignoredKey, ignored.toList()..sort());
    await _reload(prompt: false);
  }

  Future<void> _reloadPrompt() => _reload(prompt: true);

  Future<void> _reload({required bool prompt}) async {
    if (!ref.mounted) return;
    final db = ref.read(appDatabaseProvider);
    final subs = await db.getAllNonDeletedSubscriptions();
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    final groups = _groupsFrom(subs, _readIgnored(prefs));
    state = DuplicateReviewState(
      groups: groups,
      shouldPrompt: prompt && groups.isNotEmpty,
      busy: false,
    );
  }

  Future<void> _publishLocalChanges(AppDatabase db) async {
    final subs = await db.getAllNonDeletedSubscriptions();
    await NotificationService.instance.rescheduleAll(subs);
    await WidgetSnapshotService.syncFromDatabase(db);
    if (!ref.mounted) return;
    ref.read(syncControllerProvider.notifier).scheduleSyncAfterMutation();
  }

  static List<DuplicateReviewGroup> _groupsFrom(
    List<Subscription> subs,
    Set<String> ignored,
  ) {
    final byId = {for (final sub in subs) sub.id: sub};
    final found = DuplicateSubscriptions.find([
      for (final sub in subs)
        DuplicateCandidate(
          id: sub.id,
          name: sub.name,
          status: sub.status,
          updatedAtMs: sub.updatedAtMs,
        ),
    ], ignoredPairs: ignored);
    return [
      for (final group in found)
        DuplicateReviewGroup([
          for (final item in group.items)
            if (byId[item.id] != null) byId[item.id]!,
        ]),
    ];
  }

  static Set<String> _readIgnored(SharedPreferences prefs) {
    final raw = prefs.getStringList(_ignoredKey);
    if (raw != null) return raw.toSet();
    final legacy = prefs.getString(_ignoredKey);
    if (legacy == null || legacy.isEmpty) return {};
    try {
      final decoded = jsonDecode(legacy);
      if (decoded is List) {
        return decoded.map((item) => item.toString()).toSet();
      }
    } catch (_) {}
    return {};
  }
}

final duplicateReviewProvider =
    NotifierProvider<DuplicateReviewController, DuplicateReviewState>(
      DuplicateReviewController.new,
    );
