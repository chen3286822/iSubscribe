import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/database/app_database.dart';
import '../core/database/sync_mappers.dart';
import 'sync_provider.dart';

class NasAuthSession {
  const NasAuthSession({
    required this.serverUrl,
    required this.token,
    required this.username,
    required this.email,
    required this.icsPath,
  });

  final String serverUrl;
  final String token;
  final String username;
  final String email;
  final String icsPath;

  String get fullIcsUrl {
    final base = serverUrl.endsWith('/')
        ? serverUrl.substring(0, serverUrl.length - 1)
        : serverUrl;
    return '$base$icsPath';
  }
}

class NasHealthInfo {
  const NasHealthInfo({
    required this.ok,
    required this.allowRegistration,
    required this.hasUsers,
    this.version = '',
    this.error,
  });

  final bool ok;
  final bool allowRegistration;
  final bool hasUsers;
  final String version;
  final String? error;
}

class SelfHostedBackend implements SyncBackend {
  SelfHostedBackend({
    required this.serverUrl,
    required this.token,
    required this.lastSyncVersion,
    required this.onVersionUpdated,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String serverUrl;
  final String token;
  final int lastSyncVersion;
  final Future<void> Function(int newVersion) onVersionUpdated;
  final http.Client _client;

  @override
  SyncMode get mode => SyncMode.selfHosted;

  static String normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static Future<NasHealthInfo> checkHealth(String serverUrl) async {
    final base = normalizeBaseUrl(serverUrl);
    try {
      final res = await http
          .get(Uri.parse('$base/api/v1/health'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) {
        return NasHealthInfo(
          ok: false,
          allowRegistration: false,
          hasUsers: false,
          error: 'HTTP ${res.statusCode}',
        );
      }
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      return NasHealthInfo(
        ok: j['status'] == 'ok',
        allowRegistration: (j['allow_registration'] as bool?) ?? false,
        hasUsers: (j['has_users'] as bool?) ?? false,
        version: (j['version'] as String?) ?? '',
      );
    } catch (e) {
      return NasHealthInfo(
        ok: false,
        allowRegistration: false,
        hasUsers: false,
        error: e.toString(),
      );
    }
  }

  static Future<NasAuthSession> register({
    required String serverUrl,
    required String username,
    required String email,
    required String password,
  }) async {
    final base = normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username.trim(),
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 201) {
      throw Exception(j['message'] ?? 'Register failed (${res.statusCode})');
    }
    final user = j['user'] as Map<String, dynamic>;
    return NasAuthSession(
      serverUrl: base,
      token: j['token'] as String,
      username: user['username'] as String,
      email: user['email'] as String,
      icsPath: (j['ics_path'] as String?) ?? '',
    );
  }

  static Future<NasAuthSession> login({
    required String serverUrl,
    required String identifier,
    required String password,
  }) async {
    final base = normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'identifier': identifier.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(j['message'] ?? 'Login failed (${res.statusCode})');
    }
    final user = j['user'] as Map<String, dynamic>;
    return NasAuthSession(
      serverUrl: base,
      token: j['token'] as String,
      username: user['username'] as String,
      email: user['email'] as String,
      icsPath: (j['ics_path'] as String?) ?? '',
    );
  }

  static Future<String> resetIcsToken({
    required String serverUrl,
    required String token,
  }) async {
    final base = normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/auth/ics-token/reset'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 10));
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(j['message'] ?? 'Reset ICS token failed');
    }
    return (j['ics_path'] as String?) ?? '';
  }

  static Future<Map<String, double>> fetchRates(String serverUrl) async {
    final base = normalizeBaseUrl(serverUrl);
    final res = await http
        .get(Uri.parse('$base/api/v1/rates'))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Rates HTTP ${res.statusCode}');
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final raw = (j['rates'] as Map<String, dynamic>?) ?? {};
    return raw.map((k, v) => MapEntry(k.toUpperCase(), (v as num).toDouble()));
  }

  @override
  Future<SyncResult> sync(AppDatabase db) async {
    if (serverUrl.trim().isEmpty || token.trim().isEmpty) {
      return const SyncResult(success: false, message: 'Missing NAS URL or token');
    }

    final base = normalizeBaseUrl(serverUrl);
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };

    var pushedCount = 0;
    var pulledCount = 0;
    var cursor = lastSyncVersion;

    // 1. Push all local dirty changes (also seamlessly uploads offline-created history on first bind).
    final dirtySubs = await db.getDirtySubscriptions();
    final dirtyRecs = await db.getDirtyBillingRecords();
    final dirtyCats = await db.getDirtyCategories();
    final dirtyMethods = await db.getDirtyPaymentMethods();
    final dirtySettings = await db.getDirtyUserSettings();

    final hasDirty = dirtySubs.isNotEmpty ||
        dirtyRecs.isNotEmpty ||
        dirtyCats.isNotEmpty ||
        dirtyMethods.isNotEmpty ||
        dirtySettings.isNotEmpty;

    if (hasDirty) {
      final pushRes = await _client
          .post(
            Uri.parse('$base/api/v1/sync/push'),
            headers: headers,
            body: jsonEncode({
              'subscriptions': dirtySubs.map(subscriptionToSyncJson).toList(),
              'billing_records': dirtyRecs.map(billingRecordToSyncJson).toList(),
              'categories': dirtyCats.map(categoryToSyncJson).toList(),
              'payment_methods': dirtyMethods.map(paymentMethodToSyncJson).toList(),
              'user_settings': dirtySettings.map(userSettingToSyncJson).toList(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (pushRes.statusCode != 200) {
        return SyncResult(
          success: false,
          message: 'Push failed (${pushRes.statusCode})',
        );
      }

      final pushJson = jsonDecode(pushRes.body) as Map<String, dynamic>;
      final accepted = (pushJson['accepted_ids'] as Map<String, dynamic>?) ?? {};
      final acceptedSubs = List<String>.from((accepted['subscriptions'] as List?) ?? []);
      final acceptedRecs = List<String>.from((accepted['billing_records'] as List?) ?? []);
      final acceptedCats = List<String>.from((accepted['categories'] as List?) ?? []);
      final acceptedMethods = List<String>.from((accepted['payment_methods'] as List?) ?? []);
      final acceptedSettings = List<String>.from((accepted['user_settings'] as List?) ?? []);

      await db.clearDirtyFlags(
        subscriptionIds: acceptedSubs,
        billingRecordIds: acceptedRecs,
        categoryIds: acceptedCats,
        paymentMethodIds: acceptedMethods,
        userSettingIds: acceptedSettings,
      );

      final conflicts = (pushJson['conflicts'] as Map<String, dynamic>?) ?? {};
      await _applyBundleJson(db, conflicts);
      pushedCount = acceptedSubs.length +
          acceptedRecs.length +
          acceptedCats.length +
          acceptedMethods.length +
          acceptedSettings.length;
    }

    // 2. Pull incremental changes from server cursor.
    var hasMore = true;
    while (hasMore) {
      final pullRes = await _client
          .get(
            Uri.parse('$base/api/v1/sync/pull?since=$cursor&limit=500'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 15));

      if (pullRes.statusCode != 200) {
        return SyncResult(
          success: false,
          pushedCount: pushedCount,
          pulledCount: pulledCount,
          message: 'Pull failed (${pullRes.statusCode})',
        );
      }

      final pullJson = jsonDecode(pullRes.body) as Map<String, dynamic>;
      pulledCount += await _applyBundleJson(db, pullJson);
      cursor = (pullJson['server_version'] as int?) ?? cursor;
      hasMore = (pullJson['has_more'] as bool?) ?? false;
      await onVersionUpdated(cursor);
    }

    // 3. Best-effort FX rate refresh.
    try {
      final fx = await fetchRates(base);
      if (fx.isNotEmpty) {
        await db.saveExchangeRates(fx, DateTime.now().millisecondsSinceEpoch);
      }
    } catch (_) {}

    return SyncResult(
      success: true,
      pushedCount: pushedCount,
      pulledCount: pulledCount,
      serverVersion: cursor,
    );
  }

  Future<int> _applyBundleJson(AppDatabase db, Map<String, dynamic> bundle) async {
    final subs = ((bundle['subscriptions'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(subscriptionFromSyncJson)
        .toList();
    final recs = ((bundle['billing_records'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(billingRecordFromSyncJson)
        .toList();
    final cats = ((bundle['categories'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(categoryFromSyncJson)
        .toList();
    final methods = ((bundle['payment_methods'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(paymentMethodFromSyncJson)
        .toList();
    final settings = ((bundle['user_settings'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(userSettingFromSyncJson)
        .toList();

    await db.applySyncedBundle(
      remoteSubscriptions: subs,
      remoteBillingRecords: recs,
      remoteCategories: cats,
      remotePaymentMethods: methods,
      remoteUserSettings: settings,
    );
    return subs.length + recs.length + cats.length + methods.length + settings.length;
  }
}
