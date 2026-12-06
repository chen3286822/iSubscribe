import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database/app_database.dart';
import '../core/notifications/notification_service.dart';
import 'local_only_backend.dart';
import 'self_hosted_backend.dart';
import 'sync_provider.dart';
import 'webdav_backend_stub.dart';

class SyncState {
  const SyncState({
    this.mode = SyncMode.localOnly,
    this.status = SyncRunStatus.idle,
    this.serverUrl = '',
    this.token = '',
    this.username = '',
    this.email = '',
    this.icsPath = '',
    this.lastSyncVersion = 0,
    this.lastSyncAtMs,
    this.lastMessage,
  });

  final SyncMode mode;
  final SyncRunStatus status;
  final String serverUrl;
  final String token;
  final String username;
  final String email;
  final String icsPath;
  final int lastSyncVersion;
  final int? lastSyncAtMs;
  final String? lastMessage;

  bool get isNasConnected =>
      mode == SyncMode.selfHosted &&
      serverUrl.trim().isNotEmpty &&
      token.trim().isNotEmpty;

  String? get fullIcsUrl {
    if (!isNasConnected || icsPath.isEmpty) return null;
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    return '$base$icsPath';
  }

  SyncState copyWith({
    SyncMode? mode,
    SyncRunStatus? status,
    String? serverUrl,
    String? token,
    String? username,
    String? email,
    String? icsPath,
    int? lastSyncVersion,
    int? lastSyncAtMs,
    String? lastMessage,
  }) {
    return SyncState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      serverUrl: serverUrl ?? this.serverUrl,
      token: token ?? this.token,
      username: username ?? this.username,
      email: email ?? this.email,
      icsPath: icsPath ?? this.icsPath,
      lastSyncVersion: lastSyncVersion ?? this.lastSyncVersion,
      lastSyncAtMs: lastSyncAtMs ?? this.lastSyncAtMs,
      lastMessage: lastMessage,
    );
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.openDefault();
  ref.onDispose(db.close);
  return db;
});

class SyncController extends Notifier<SyncState> {
  static const _kMode = 'sync_mode';
  static const _kUrl = 'sync_nas_url';
  static const _kToken = 'sync_nas_token';
  static const _kUsername = 'sync_nas_username';
  static const _kEmail = 'sync_nas_email';
  static const _kIcsPath = 'sync_nas_ics_path';
  static const _kVersion = 'sync_nas_version';
  static const _kLastAt = 'sync_last_at_ms';

  Timer? _debounce;

  @override
  SyncState build() {
    ref.onDispose(() => _debounce?.cancel());
    _load();
    return const SyncState();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeStr = prefs.getString(_kMode) ?? 'localOnly';
    final mode = SyncMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => SyncMode.localOnly,
    );
    state = SyncState(
      mode: mode,
      status: SyncRunStatus.idle,
      serverUrl: prefs.getString(_kUrl) ?? '',
      token: prefs.getString(_kToken) ?? '',
      username: prefs.getString(_kUsername) ?? '',
      email: prefs.getString(_kEmail) ?? '',
      icsPath: prefs.getString(_kIcsPath) ?? '',
      lastSyncVersion: prefs.getInt(_kVersion) ?? 0,
      lastSyncAtMs: prefs.getInt(_kLastAt),
    );
    if (state.isNasConnected) {
      await syncNow();
    }
  }

  Future<void> switchToLocalOnly() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMode, SyncMode.localOnly.name);
    state = state.copyWith(
      mode: SyncMode.localOnly,
      status: SyncRunStatus.idle,
      lastMessage: null,
    );
  }

  Future<void> switchMode(SyncMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMode, mode.name);
    state = state.copyWith(mode: mode, status: SyncRunStatus.idle);
  }

  Future<void> bindNasSession(NasAuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMode, SyncMode.selfHosted.name);
    await prefs.setString(_kUrl, session.serverUrl);
    await prefs.setString(_kToken, session.token);
    await prefs.setString(_kUsername, session.username);
    await prefs.setString(_kEmail, session.email);
    await prefs.setString(_kIcsPath, session.icsPath);
    await prefs.setInt(_kVersion, 0);

    state = state.copyWith(
      mode: SyncMode.selfHosted,
      serverUrl: session.serverUrl,
      token: session.token,
      username: session.username,
      email: session.email,
      icsPath: session.icsPath,
      lastSyncVersion: 0,
      status: SyncRunStatus.idle,
    );

    await syncNow();
  }

  Future<void> disconnectNas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMode, SyncMode.localOnly.name);
    await prefs.remove(_kToken);
    await prefs.remove(_kVersion);
    await prefs.remove(_kIcsPath);
    state = state.copyWith(
      mode: SyncMode.localOnly,
      token: '',
      icsPath: '',
      lastSyncVersion: 0,
      status: SyncRunStatus.idle,
    );
  }

  Future<void> resetIcsToken() async {
    if (!state.isNasConnected) return;
    final newPath = await SelfHostedBackend.resetIcsToken(
      serverUrl: state.serverUrl,
      token: state.token,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kIcsPath, newPath);
    state = state.copyWith(icsPath: newPath);
  }

  void scheduleSyncAfterMutation() {
    if (!state.isNasConnected) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      syncNow();
    });
  }

  Future<SyncResult> syncNow() async {
    final db = ref.read(appDatabaseProvider);
    final backend = _buildBackend();
    if (backend is LocalOnlyBackend) {
      return backend.sync(db);
    }

    state = state.copyWith(status: SyncRunStatus.syncing);
    try {
      final result = await backend.sync(db);
      final now = DateTime.now().millisecondsSinceEpoch;
      if (result.success) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kLastAt, now);
        state = state.copyWith(
          status: SyncRunStatus.synced,
          lastSyncAtMs: now,
          lastMessage: null,
        );
        final subs = await db.getAllNonDeletedSubscriptions();
        await NotificationService.instance.rescheduleAll(subs);
      } else {
        state = state.copyWith(
          status: SyncRunStatus.error,
          lastMessage: result.message,
        );
      }
      return result;
    } catch (e) {
      state = state.copyWith(
        status: SyncRunStatus.error,
        lastMessage: e.toString(),
      );
      return SyncResult(success: false, message: e.toString());
    }
  }

  Future<bool> refreshExchangeRatesOnline() async {
    final db = ref.read(appDatabaseProvider);
    try {
      if (state.isNasConnected) {
        final rates = await SelfHostedBackend.fetchRates(state.serverUrl);
        if (rates.isNotEmpty) {
          await db.saveExchangeRates(rates, DateTime.now().millisecondsSinceEpoch);
          return true;
        }
      }
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (j['rates'] as Map<String, dynamic>?) ?? {};
        final parsed = raw.map(
          (k, v) => MapEntry(k.toUpperCase(), (v as num).toDouble()),
        );
        parsed['USD'] = 1.0;
        await db.saveExchangeRates(parsed, DateTime.now().millisecondsSinceEpoch);
        return true;
      }
    } catch (_) {}
    return false;
  }

  SyncBackend _buildBackend() {
    switch (state.mode) {
      case SyncMode.localOnly:
        return const LocalOnlyBackend();
      case SyncMode.selfHosted:
        return SelfHostedBackend(
          serverUrl: state.serverUrl,
          token: state.token,
          lastSyncVersion: state.lastSyncVersion,
          onVersionUpdated: (newVersion) async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(_kVersion, newVersion);
            state = state.copyWith(lastSyncVersion: newVersion);
          },
        );
      case SyncMode.webdav:
        return const WebDavBackendStub();
    }
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
