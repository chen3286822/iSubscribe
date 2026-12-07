import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/database/app_database.dart';
import '../../core/presets/preset_repository.dart';
import '../features/subscriptions/subscription_prefill.dart';
import 'self_hosted_backend.dart';
import 'sync_controller.dart';

class NotifierChannel {
  const NotifierChannel({
    required this.id,
    required this.type,
    required this.name,
    required this.enabled,
    required this.monthlySummaryEnabled,
    required this.config,
    required this.hasSecret,
  });

  factory NotifierChannel.fromJson(Map<String, dynamic> j) {
    return NotifierChannel(
      id: j['id'] as String,
      type: j['type'] as String,
      name: j['name'] as String,
      enabled: (j['enabled'] as bool?) ?? true,
      monthlySummaryEnabled: (j['monthly_summary_enabled'] as bool?) ?? true,
      config: Map<String, dynamic>.from((j['config'] as Map?) ?? {}),
      hasSecret: (j['has_secret'] as bool?) ?? false,
    );
  }

  final String id;
  final String type; // bark | webhook | smtp
  final String name;
  final bool enabled;
  final bool monthlySummaryEnabled;
  final Map<String, dynamic> config;
  final bool hasSecret;
}

class ImapConfigModel {
  const ImapConfigModel({
    this.enabled = false,
    this.host = '',
    this.port = 993,
    this.username = '',
    this.hasPassword = false,
    this.useTls = true,
    this.mailbox = 'INBOX',
    this.scanIntervalMinutes = 60,
    this.lookbackDays = 30,
    this.senderFilters = const [],
    this.lastScanAtMs,
    this.lastError,
  });

  factory ImapConfigModel.fromJson(Map<String, dynamic> j) {
    return ImapConfigModel(
      enabled: (j['enabled'] as bool?) ?? false,
      host: (j['host'] as String?) ?? '',
      port: (j['port'] as int?) ?? 993,
      username: (j['username'] as String?) ?? '',
      hasPassword: (j['has_password'] as bool?) ?? false,
      useTls: (j['use_tls'] as bool?) ?? true,
      mailbox: (j['mailbox'] as String?) ?? 'INBOX',
      scanIntervalMinutes: (j['scan_interval_minutes'] as int?) ?? 60,
      lookbackDays: (j['lookback_days'] as int?) ?? 30,
      senderFilters: List<String>.from((j['sender_filters'] as List?) ?? []),
      lastScanAtMs: (j['last_scan_at_ms'] as num?)?.toInt(),
      lastError: j['last_error'] as String?,
    );
  }

  final bool enabled;
  final String host;
  final int port;
  final String username;
  final bool hasPassword;
  final bool useTls;
  final String mailbox;
  final int scanIntervalMinutes;
  final int lookbackDays;
  final List<String> senderFilters;
  final int? lastScanAtMs;
  final String? lastError;
}

class SubscriptionDraftModel {
  const SubscriptionDraftModel({
    required this.id,
    required this.source,
    required this.messageUid,
    required this.sender,
    required this.subject,
    required this.receivedDate,
    required this.snippet,
    required this.suggestedName,
    required this.suggestedPrice,
    required this.suggestedCurrency,
    required this.suggestedCycleUnit,
    required this.suggestedCycleCount,
    required this.suggestedType,
    this.suggestedNextBillingDate,
    required this.confidence,
    required this.status,
  });

  factory SubscriptionDraftModel.fromJson(Map<String, dynamic> j) {
    return SubscriptionDraftModel(
      id: j['id'] as String,
      source: (j['source'] as String?) ?? 'imap',
      messageUid: (j['message_uid'] as String?) ?? '',
      sender: (j['sender'] as String?) ?? '',
      subject: (j['subject'] as String?) ?? '',
      receivedDate: (j['received_date'] as String?) ?? '',
      snippet: (j['snippet'] as String?) ?? '',
      suggestedName: (j['suggested_name'] as String?) ?? '',
      suggestedPrice: (j['suggested_price'] as num?)?.toDouble() ?? 0.0,
      suggestedCurrency: (j['suggested_currency'] as String?) ?? 'CNY',
      suggestedCycleUnit: (j['suggested_cycle_unit'] as String?) ?? 'month',
      suggestedCycleCount: (j['suggested_cycle_count'] as int?) ?? 1,
      suggestedType: (j['suggested_type'] as String?) ?? 'recurring',
      suggestedNextBillingDate: j['suggested_next_billing_date'] as String?,
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0.7,
      status: (j['status'] as String?) ?? 'pending',
    );
  }

  final String id;
  final String source;
  final String messageUid;
  final String sender;
  final String subject;
  final String receivedDate;
  final String snippet;
  final String suggestedName;
  final double suggestedPrice;
  final String suggestedCurrency;
  final String suggestedCycleUnit;
  final int suggestedCycleCount;
  final String suggestedType;
  final String? suggestedNextBillingDate;
  final double confidence;
  final String status;

  SubscriptionPrefill toPrefill() {
    final lower = suggestedName.toLowerCase();
    final matched = PresetRepository.activePresets.where((p) {
      final pn = p.name.toLowerCase();
      if (lower.contains(pn) || pn.contains(lower) || lower.contains(p.key)) {
        return true;
      }
      return p.plans.any((plan) {
        final planLower = plan.resolvedName(p.name).toLowerCase();
        return lower.contains(planLower) || planLower.contains(lower);
      });
    }).firstOrNull;

    return SubscriptionPrefill(
      name: suggestedName,
      price: suggestedPrice,
      currency: suggestedCurrency,
      subscriptionType: suggestedType,
      renewalMode: 'auto',
      billingCycleUnit: suggestedCycleUnit,
      billingCycleCount: suggestedCycleCount,
      startDate: AppDatabase.parseDate(receivedDate),
      nextBillingDate: AppDatabase.parseDate(suggestedNextBillingDate),
      notes: subject,
      providerKey: matched?.key,
      iconName: matched?.icon ?? 'credit_card',
      brandColor: matched?.color ?? '#007AFF',
      categoryId: matched != null ? 'cat-${matched.category}' : null,
      url: matched?.url.isNotEmpty == true ? matched!.url : null,
      sourceDraftId: id,
    );
  }
}

class NasPhase23Api {
  const NasPhase23Api._();

  static Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static String _errMsg(http.Response res, String fallback) {
    try {
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      if (j['message'] is String && (j['message'] as String).isNotEmpty) {
        return j['message'] as String;
      }
    } catch (_) {}
    return '$fallback (HTTP ${res.statusCode})';
  }

  // --- Notifiers ---

  static Future<List<NotifierChannel>> listNotifiers({
    required String serverUrl,
    required String token,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .get(Uri.parse('$base/api/v1/notifiers'), headers: _headers(token))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to load notifiers'));
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return ((j['channels'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(NotifierChannel.fromJson)
        .toList();
  }

  static Future<NotifierChannel> createNotifier({
    required String serverUrl,
    required String token,
    required String type,
    required String name,
    required bool enabled,
    required bool monthlySummaryEnabled,
    required Map<String, dynamic> config,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/notifiers'),
          headers: _headers(token),
          body: jsonEncode({
            'type': type,
            'name': name,
            'enabled': enabled,
            'monthly_summary_enabled': monthlySummaryEnabled,
            'config': config,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 201) {
      throw Exception(_errMsg(res, 'Failed to create notifier'));
    }
    return NotifierChannel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<NotifierChannel> updateNotifier({
    required String serverUrl,
    required String token,
    required String id,
    required String type,
    required String name,
    required bool enabled,
    required bool monthlySummaryEnabled,
    required Map<String, dynamic> config,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .put(
          Uri.parse('$base/api/v1/notifiers/$id'),
          headers: _headers(token),
          body: jsonEncode({
            'type': type,
            'name': name,
            'enabled': enabled,
            'monthly_summary_enabled': monthlySummaryEnabled,
            'config': config,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to update notifier'));
    }
    return NotifierChannel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<void> deleteNotifier({
    required String serverUrl,
    required String token,
    required String id,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .delete(
          Uri.parse('$base/api/v1/notifiers/$id'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to delete notifier'));
    }
  }

  static Future<void> testNotifier({
    required String serverUrl,
    required String token,
    required String id,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/notifiers/$id/test'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Test push failed'));
    }
  }

  static Future<int> sendMonthlySummary({
    required String serverUrl,
    required String token,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/notifiers/monthly-summary/send'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Send monthly summary failed'));
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return (j['sent'] as int?) ?? 0;
  }

  // --- IMAP & Drafts ---

  static Future<ImapConfigModel> getImapConfig({
    required String serverUrl,
    required String token,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .get(Uri.parse('$base/api/v1/imap/config'), headers: _headers(token))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to load IMAP config'));
    }
    return ImapConfigModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<ImapConfigModel> saveImapConfig({
    required String serverUrl,
    required String token,
    required bool enabled,
    required String host,
    required int port,
    required String username,
    required String password,
    required bool useTls,
    required String mailbox,
    required int scanIntervalMinutes,
    required int lookbackDays,
    required List<String> senderFilters,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .put(
          Uri.parse('$base/api/v1/imap/config'),
          headers: _headers(token),
          body: jsonEncode({
            'enabled': enabled,
            'host': host,
            'port': port,
            'username': username,
            'password': password,
            'use_tls': useTls,
            'mailbox': mailbox,
            'scan_interval_minutes': scanIntervalMinutes,
            'lookback_days': lookbackDays,
            'sender_filters': senderFilters,
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to save IMAP config'));
    }
    return ImapConfigModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<(int scanned, int created)> triggerImapScan({
    required String serverUrl,
    required String token,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(Uri.parse('$base/api/v1/imap/scan'), headers: _headers(token))
        .timeout(const Duration(seconds: 45));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'IMAP scan failed'));
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return (
      (j['scanned'] as int?) ?? 0,
      (j['created_drafts'] as int?) ?? 0,
    );
  }

  static Future<List<SubscriptionDraftModel>> listDrafts({
    required String serverUrl,
    required String token,
    String status = 'pending',
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .get(
          Uri.parse('$base/api/v1/drafts?status=$status'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to load drafts'));
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return ((j['drafts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(SubscriptionDraftModel.fromJson)
        .toList();
  }

  static Future<void> confirmDraft({
    required String serverUrl,
    required String token,
    required String id,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/drafts/$id/confirm'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to confirm draft'));
    }
  }

  static Future<void> dismissDraft({
    required String serverUrl,
    required String token,
    required String id,
  }) async {
    final base = SelfHostedBackend.normalizeBaseUrl(serverUrl);
    final res = await http
        .post(
          Uri.parse('$base/api/v1/drafts/$id/dismiss'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception(_errMsg(res, 'Failed to dismiss draft'));
    }
  }
}

final pendingDraftCountProvider = FutureProvider<int>((ref) async {
  final sync = ref.watch(syncControllerProvider);
  if (!sync.isNasConnected) return 0;
  try {
    final drafts = await NasPhase23Api.listDrafts(
      serverUrl: sync.serverUrl,
      token: sync.token,
      status: 'pending',
    );
    return drafts.length;
  } catch (_) {
    return 0;
  }
});
