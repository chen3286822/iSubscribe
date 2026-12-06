import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/database/app_database.dart';
import '../core/database/sync_mappers.dart';
import 'sync_provider.dart';

class WebDavConfig {
  const WebDavConfig({
    required this.serverUrl,
    this.remoteDir = 'iSubscribe',
    required this.username,
    required this.password,
  });

  final String serverUrl;
  final String remoteDir;
  final String username;
  final String password;

  bool get isValid =>
      serverUrl.trim().isNotEmpty && username.trim().isNotEmpty;
}

class WebDavTestResult {
  const WebDavTestResult({required this.ok, this.message});

  final bool ok;
  final String? message;
}

/// WebDAV synchronization backend compatible with Jianguoyun, Synology WebDAV, and Nextcloud.
class WebDavBackend implements SyncBackend {
  WebDavBackend({
    required this.config,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const String syncFileName = 'isubscribe_sync.json';

  final WebDavConfig config;
  final http.Client _client;

  @override
  SyncMode get mode => SyncMode.webdav;

  static String normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'https://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static List<String> normalizeDirSegments(String remoteDir) {
    return remoteDir
        .split('/')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static Uri buildFileUri(String serverUrl, String remoteDir, String fileName) {
    final base = Uri.parse(normalizeUrl(serverUrl));
    final segments = [
      ...base.pathSegments.where((s) => s.isNotEmpty),
      ...normalizeDirSegments(remoteDir),
      fileName,
    ];
    return base.replace(pathSegments: segments);
  }

  static Map<String, String> buildAuthHeaders(WebDavConfig config) {
    final token =
        base64Encode(utf8.encode('${config.username}:${config.password}'));
    return {
      'Authorization': 'Basic $token',
    };
  }

  static Future<WebDavTestResult> testConnection(
    WebDavConfig config, {
    http.Client? client,
  }) async {
    if (config.serverUrl.trim().isEmpty) {
      return const WebDavTestResult(ok: false, message: 'Missing WebDAV URL');
    }
    final c = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final baseUri = Uri.parse('${normalizeUrl(config.serverUrl)}/');
      final req = http.Request('PROPFIND', baseUri)
        ..headers.addAll({
          ...buildAuthHeaders(config),
          'Depth': '0',
        });
      final streamed = await c.send(req).timeout(const Duration(seconds: 8));
      final code = streamed.statusCode;
      if (code == 401 || code == 403) {
        return WebDavTestResult(ok: false, message: 'Auth failed (HTTP $code)');
      }
      if (code >= 200 && code < 300 || code == 404) {
        return const WebDavTestResult(ok: true);
      }
      return WebDavTestResult(ok: false, message: 'HTTP $code');
    } catch (e) {
      return WebDavTestResult(ok: false, message: e.toString());
    } finally {
      if (shouldClose) c.close();
    }
  }

  @override
  Future<SyncResult> sync(AppDatabase db) async {
    if (!config.isValid) {
      return const SyncResult(
        success: false,
        message: 'Missing WebDAV URL or username',
      );
    }

    final headers = buildAuthHeaders(config);
    final fileUri = buildFileUri(
      config.serverUrl,
      config.remoteDir,
      syncFileName,
    );

    var remoteMissing = false;
    Map<String, dynamic> remoteBundle = const {};
    final getRes = await _client
        .get(fileUri, headers: headers)
        .timeout(const Duration(seconds: 15));

    if (getRes.statusCode == 401 || getRes.statusCode == 403) {
      return SyncResult(
        success: false,
        message: 'WebDAV authentication failed (${getRes.statusCode})',
      );
    } else if (getRes.statusCode == 404) {
      remoteMissing = true;
      await _ensureRemoteDirectory(headers);
    } else if (getRes.statusCode >= 200 && getRes.statusCode < 300) {
      if (getRes.body.trim().isNotEmpty) {
        final decoded = jsonDecode(getRes.body);
        if (decoded is Map<String, dynamic>) {
          remoteBundle = decoded;
        }
      }
    } else {
      return SyncResult(
        success: false,
        message: 'WebDAV GET failed (${getRes.statusCode})',
      );
    }

    // Track remote updated_at_ms by table/id to compute pulledCount & upload necessity accurately.
    final remoteSubMap = _indexUpdatedMs(remoteBundle['subscriptions']);
    final remoteRecMap = _indexUpdatedMs(remoteBundle['billing_records']);
    final remoteCatMap = _indexUpdatedMs(remoteBundle['categories']);
    final remoteMethodMap = _indexUpdatedMs(remoteBundle['payment_methods']);
    final remoteSettingMap = _indexUpdatedMs(remoteBundle['user_settings']);

    final localSubsBefore = await db.getAllSubscriptionsIncludingDeleted();
    final localRecsBefore = await db.getAllBillingRecordsIncludingDeleted();
    final localCatsBefore = await db.getAllCategoriesIncludingDeleted();
    final localMethodsBefore = await db.getAllPaymentMethodsIncludingDeleted();
    final localSettingsBefore = await db.getAllUserSettingsIncludingDeleted();

    final remoteSubs = ((remoteBundle['subscriptions'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(subscriptionFromSyncJson)
        .toList();
    final remoteRecs = ((remoteBundle['billing_records'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(billingRecordFromSyncJson)
        .toList();
    final remoteCats = ((remoteBundle['categories'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(categoryFromSyncJson)
        .toList();
    final remoteMethods = ((remoteBundle['payment_methods'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(paymentMethodFromSyncJson)
        .toList();
    final remoteSettings = ((remoteBundle['user_settings'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(userSettingFromSyncJson)
        .toList();

    final pulledCount = _countNewerRemote(
          remoteSubs.map((e) => (e.id, e.updatedAtMs)),
          {for (final e in localSubsBefore) e.id: e.updatedAtMs},
        ) +
        _countNewerRemote(
          remoteRecs.map((e) => (e.id, e.updatedAtMs)),
          {for (final e in localRecsBefore) e.id: e.updatedAtMs},
        ) +
        _countNewerRemote(
          remoteCats.map((e) => (e.id, e.updatedAtMs)),
          {for (final e in localCatsBefore) e.id: e.updatedAtMs},
        ) +
        _countNewerRemote(
          remoteMethods.map((e) => (e.id, e.updatedAtMs)),
          {for (final e in localMethodsBefore) e.id: e.updatedAtMs},
        ) +
        _countNewerRemote(
          remoteSettings.map((e) => (e.id, e.updatedAtMs)),
          {for (final e in localSettingsBefore) e.id: e.updatedAtMs},
        );

    if (remoteBundle.isNotEmpty) {
      await db.applySyncedBundle(
        remoteSubscriptions: remoteSubs,
        remoteBillingRecords: remoteRecs,
        remoteCategories: remoteCats,
        remotePaymentMethods: remoteMethods,
        remoteUserSettings: remoteSettings,
      );
    }

    // Read full merged local state including deleted tombstones.
    final mergedSubs = await db.getAllSubscriptionsIncludingDeleted();
    final mergedRecs = await db.getAllBillingRecordsIncludingDeleted();
    final mergedCats = await db.getAllCategoriesIncludingDeleted();
    final mergedMethods = await db.getAllPaymentMethodsIncludingDeleted();
    final mergedSettings = await db.getAllUserSettingsIncludingDeleted();

    final dirtyOrAheadCount =
        _countLocalAheadOrDirty(
          mergedSubs.map((e) => (e.id, e.updatedAtMs, e.isDirty)),
          remoteSubMap,
        ) +
        _countLocalAheadOrDirty(
          mergedRecs.map((e) => (e.id, e.updatedAtMs, e.isDirty)),
          remoteRecMap,
        ) +
        _countLocalAheadOrDirty(
          mergedCats.map((e) => (e.id, e.updatedAtMs, e.isDirty)),
          remoteCatMap,
        ) +
        _countLocalAheadOrDirty(
          mergedMethods.map((e) => (e.id, e.updatedAtMs, e.isDirty)),
          remoteMethodMap,
        ) +
        _countLocalAheadOrDirty(
          mergedSettings.map((e) => (e.id, e.updatedAtMs, e.isDirty)),
          remoteSettingMap,
        );

    final needsUpload = remoteMissing || dirtyOrAheadCount > 0;
    var pushedCount = 0;

    if (needsUpload) {
      final payload = jsonEncode({
        'schema_version': 2,
        'synced_at_ms': DateTime.now().millisecondsSinceEpoch,
        'subscriptions': mergedSubs.map(subscriptionToSyncJson).toList(),
        'billing_records': mergedRecs.map(billingRecordToSyncJson).toList(),
        'categories': mergedCats.map(categoryToSyncJson).toList(),
        'payment_methods': mergedMethods.map(paymentMethodToSyncJson).toList(),
        'user_settings': mergedSettings.map(userSettingToSyncJson).toList(),
      });

      final putRes = await _client
          .put(
            fileUri,
            headers: {
              ...headers,
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: payload,
          )
          .timeout(const Duration(seconds: 20));

      if (putRes.statusCode < 200 || putRes.statusCode >= 300) {
        return SyncResult(
          success: false,
          pulledCount: pulledCount,
          message: 'WebDAV PUT failed (${putRes.statusCode})',
        );
      }

      await db.clearDirtyFlags(
        subscriptionIds: mergedSubs.map((e) => e.id).toList(),
        billingRecordIds: mergedRecs.map((e) => e.id).toList(),
        categoryIds: mergedCats.map((e) => e.id).toList(),
        paymentMethodIds: mergedMethods.map((e) => e.id).toList(),
        userSettingIds: mergedSettings.map((e) => e.id).toList(),
      );

      pushedCount = dirtyOrAheadCount;
    }

    return SyncResult(
      success: true,
      pushedCount: pushedCount,
      pulledCount: pulledCount,
    );
  }

  Future<void> _ensureRemoteDirectory(Map<String, String> headers) async {
    final base = Uri.parse(normalizeUrl(config.serverUrl));
    final baseSegs = base.pathSegments.where((s) => s.isNotEmpty).toList();
    final dirSegs = normalizeDirSegments(config.remoteDir);
    for (var i = 1; i <= dirSegs.length; i++) {
      final uri = base.replace(pathSegments: [...baseSegs, ...dirSegs.take(i)]);
      final req = http.Request('MKCOL', uri)..headers.addAll(headers);
      try {
        final res = await _client.send(req).timeout(const Duration(seconds: 8));
        await res.stream.drain<void>();
      } catch (_) {}
    }
  }

  static Map<String, int> _indexUpdatedMs(dynamic listRaw) {
    final map = <String, int>{};
    if (listRaw is! List) return map;
    for (final item in listRaw) {
      if (item is Map<String, dynamic>) {
        final id = item['id'] as String?;
        final updated = (item['updated_at_ms'] as num?)?.toInt();
        if (id != null && updated != null) {
          map[id] = updated;
        }
      }
    }
    return map;
  }

  static int _countNewerRemote(
    Iterable<(String, int)> remote,
    Map<String, int> localUpdated,
  ) {
    var count = 0;
    for (final (id, remoteUpdated) in remote) {
      final local = localUpdated[id];
      if (local == null || remoteUpdated > local) {
        count++;
      }
    }
    return count;
  }

  static int _countLocalAheadOrDirty(
    Iterable<(String, int, bool)> local,
    Map<String, int> remoteUpdated,
  ) {
    var count = 0;
    for (final (id, localUpdated, isDirty) in local) {
      final remote = remoteUpdated[id];
      if (isDirty || remote == null || localUpdated > remote) {
        count++;
      }
    }
    return count;
  }
}
