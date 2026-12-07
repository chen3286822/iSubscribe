import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../features/subscriptions/subscription_prefill.dart';
import '../database/app_database.dart';
import '../domain/billing_calculator.dart';
import '../presets/preset_repository.dart';
import 'ai_config.dart';

class ParsedSubscriptionDraft {
  const ParsedSubscriptionDraft({
    required this.name,
    required this.price,
    this.renewalPrice,
    this.voucherAmount,
    this.currency = 'CNY',
    this.subscriptionType = 'recurring',
    this.renewalMode = 'auto',
    this.billingCycleUnit = 'month',
    this.billingCycleCount = 1,
    this.startDate,
    this.nextBillingDate,
    this.trialEndDate,
    this.url,
    this.notes,
    this.providerKey,
    this.iconName = 'credit_card',
    this.brandColor = '#007AFF',
    this.categoryId,
    this.confidence = 0.75,
    this.usedAi = false,
  });

  final String name;
  final double price;
  final double? renewalPrice;
  final double? voucherAmount;
  final String currency;
  final String subscriptionType;
  final String renewalMode;
  final String billingCycleUnit;
  final int billingCycleCount;
  final String? startDate;
  final String? nextBillingDate;
  final String? trialEndDate;
  final String? url;
  final String? notes;
  final String? providerKey;
  final String iconName;
  final String brandColor;
  final String? categoryId;
  final double confidence;
  final bool usedAi;

  SubscriptionPrefill toPrefill({String? sourceDraftId}) {
    return SubscriptionPrefill(
      name: name,
      price: price,
      renewalPrice: renewalPrice,
      voucherAmount: voucherAmount,
      currency: currency,
      subscriptionType: subscriptionType,
      renewalMode: renewalMode,
      billingCycleUnit: billingCycleUnit,
      billingCycleCount: billingCycleCount,
      startDate: AppDatabase.parseDate(startDate),
      nextBillingDate: AppDatabase.parseDate(nextBillingDate),
      trialEndDate: AppDatabase.parseDate(trialEndDate),
      url: url,
      notes: notes,
      providerKey: providerKey,
      iconName: iconName,
      brandColor: brandColor,
      categoryId: categoryId,
      sourceDraftId: sourceDraftId,
    );
  }
}

class AiTestResult {
  const AiTestResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}

class AiBillParser {
  const AiBillParser._();

  static const String _systemPrompt = '''
You are an expert subscription billing extractor for iSubscribe.
Extract a single subscription object from the provided receipt screenshot, SMS, or email text.
Return STRICT JSON ONLY (no markdown, no explanation) with these exact keys:
{
  "name": "Service name (e.g. ChatGPT Plus, iCloud+, Spotify)",
  "price": 20.0,
  "renewal_price": null,
  "voucher_amount": null,
  "currency": "3-letter ISO code like CNY, USD, HKD, EUR, JPY, GBP",
  "subscription_type": "recurring | trial | one_time",
  "renewal_mode": "auto | manual",
  "billing_cycle_unit": "day | week | month | year | once",
  "billing_cycle_count": 1,
  "start_date": "YYYY-MM-DD or null",
  "next_billing_date": "YYYY-MM-DD or null",
  "trial_end_date": "YYYY-MM-DD or null",
  "url": "official website or null",
  "notes": "short billing note or null",
  "confidence": 0.9
}
''';

  static Future<AiTestResult> testConnection(
    AiConfig config, {
    http.Client? client,
  }) async {
    if (!config.isConfigured) {
      return const AiTestResult(
        ok: false,
        message: 'Base URL and Model are required',
      );
    }
    final c = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final headers = _authHeaders(config);
      final modelsUri = Uri.parse('${config.normalizedBaseUrl}/models');
      final res =
          await c.get(modelsUri, headers: headers).timeout(const Duration(seconds: 10));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return AiTestResult(ok: true, message: 'OK (${config.model})');
      }

      // Fallback to a tiny chat completion probe for endpoints without /models.
      final chatUri =
          Uri.parse('${config.normalizedBaseUrl}/chat/completions');
      final chatRes = await c
          .post(
            chatUri,
            headers: {...headers, 'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': config.model,
              'messages': [
                {'role': 'user', 'content': 'ping'},
              ],
              'max_tokens': 4,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (chatRes.statusCode >= 200 && chatRes.statusCode < 300) {
        return AiTestResult(ok: true, message: 'OK (${config.model})');
      }
      return AiTestResult(
        ok: false,
        message: 'HTTP ${chatRes.statusCode}: ${_shortError(chatRes.body)}',
      );
    } catch (e) {
      return AiTestResult(ok: false, message: e.toString());
    } finally {
      if (shouldClose) c.close();
    }
  }

  static Future<ParsedSubscriptionDraft> parse({
    required AiConfig config,
    String? rawText,
    Uint8List? imageBytes,
    String imageMimeType = 'image/png',
    http.Client? client,
    DateTime? now,
  }) async {
    final trimmedText = (rawText ?? '').trim();
    if (trimmedText.isEmpty && (imageBytes == null || imageBytes.isEmpty)) {
      throw ArgumentError('Either rawText or imageBytes must be provided.');
    }

    if (!config.isConfigured) {
      if (imageBytes != null && trimmedText.isEmpty) {
        throw StateError('AI model is not configured for screenshot parsing.');
      }
      return parseHeuristic(trimmedText, now: now);
    }

    final c = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final dynamic userContent;
      if (imageBytes != null && imageBytes.isNotEmpty) {
        final b64 = base64Encode(imageBytes);
        userContent = [
          {
            'type': 'text',
            'text': trimmedText.isNotEmpty
                ? 'Extract subscription billing details from this screenshot and note: $trimmedText'
                : 'Extract subscription billing details from this payment/receipt screenshot.',
          },
          {
            'type': 'image_url',
            'image_url': {
              'url': 'data:$imageMimeType;base64,$b64',
            },
          },
        ];
      } else {
        userContent = trimmedText;
      }

      final uri = Uri.parse('${config.normalizedBaseUrl}/chat/completions');
      final res = await c
          .post(
            uri,
            headers: {
              ..._authHeaders(config),
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': config.model,
              'temperature': 0.1,
              'messages': [
                {'role': 'system', 'content': _systemPrompt},
                {'role': 'user', 'content': userContent},
              ],
            }),
          )
          .timeout(const Duration(seconds: 35));

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('AI HTTP ${res.statusCode}: ${_shortError(res.body)}');
      }

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = (decoded['choices'] as List?) ?? [];
      if (choices.isEmpty) {
        throw Exception('AI response contained no choices');
      }
      final msg =
          (choices.first as Map<String, dynamic>)['message'] as Map<String, dynamic>?;
      final content = _extractMessageText(msg?['content']);
      final jsonMap = _extractJsonObject(content);
      return _fromAiJson(jsonMap, now: now);
    } finally {
      if (shouldClose) c.close();
    }
  }

  /// Offline heuristic parser for bill/SMS/email text when AI is not configured or offline.
  static ParsedSubscriptionDraft parseHeuristic(
    String rawText, {
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final text = rawText.trim();
    final lower = text.toLowerCase();

    // 1. Try matching a built-in preset by plan name, preset name, key, or token.
    ServicePreset? matchedPreset;
    PresetPlan? matchedPlan;
    for (final p in PresetRepository.activePresets) {
      for (final plan in p.plans) {
        final planNameLower = plan.resolvedName(p.name).toLowerCase();
        if (lower.contains(planNameLower)) {
          matchedPreset = p;
          matchedPlan = plan;
          break;
        }
      }
      if (matchedPreset != null) break;
      final keyLower = p.key.toLowerCase();
      final nameLower = p.name.toLowerCase();
      final firstToken = nameLower.split(' ').first;
      if (lower.contains(nameLower) ||
          lower.contains(keyLower) ||
          (firstToken.length >= 4 && lower.contains(firstToken))) {
        matchedPreset = p;
        break;
      }
    }

    // 2. Extract amount & currency.
    double price = matchedPlan?.price ?? matchedPreset?.price ?? 0.0;
    String currency =
        matchedPlan?.currency ?? matchedPreset?.currency ?? 'CNY';

    final codePrefix = RegExp(
      r'\b(CNY|RMB|USD|EUR|GBP|HKD|JPY|TWD|SGD|AUD|CAD|KRW|TRY)\s*([0-9]+(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    ).firstMatch(text);
    final symMatch = RegExp(
      r'(US\$|HK\$|NT\$|S\$|A\$|C\$|JP¥|￥|¥|\$|€|£|₩)\s*([0-9]+(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)',
    ).firstMatch(text);
    final codeSuffix = RegExp(
      r'([0-9]+(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)\s*(CNY|RMB|USD|EUR|GBP|HKD|JPY|TWD|SGD|AUD|CAD|KRW|TRY)\b',
      caseSensitive: false,
    ).firstMatch(text);
    final yuanMatch = RegExp(r'([0-9]+(?:\.[0-9]{1,2})?)\s*元').firstMatch(text);

    if (codePrefix != null) {
      currency = _normCurrency(codePrefix.group(1)!);
      price = double.tryParse(codePrefix.group(2)!.replaceAll(',', '')) ?? price;
    } else if (symMatch != null) {
      currency = _symbolToCurrency(symMatch.group(1)!);
      price = double.tryParse(symMatch.group(2)!.replaceAll(',', '')) ?? price;
    } else if (codeSuffix != null) {
      currency = _normCurrency(codeSuffix.group(2)!);
      price = double.tryParse(codeSuffix.group(1)!.replaceAll(',', '')) ?? price;
    } else if (yuanMatch != null) {
      currency = 'CNY';
      price = double.tryParse(yuanMatch.group(1)!) ?? price;
    }

    // 3. Infer billing cycle.
    var cycleUnit = matchedPlan?.unit ?? matchedPreset?.unit ?? 'month';
    var cycleCount = matchedPlan?.count ?? matchedPreset?.count ?? 1;
    if (lower.contains('年付') ||
        lower.contains('包年') ||
        lower.contains('年度') ||
        lower.contains('annual') ||
        lower.contains('yearly') ||
        lower.contains('/year')) {
      cycleUnit = 'year';
      cycleCount = 1;
    } else if (lower.contains('季付') ||
        lower.contains('包季') ||
        lower.contains('quarter')) {
      cycleUnit = 'month';
      cycleCount = 3;
    } else if (lower.contains('周付') ||
        lower.contains('weekly') ||
        lower.contains('/week')) {
      cycleUnit = 'week';
      cycleCount = 1;
    } else if (lower.contains('月付') ||
        lower.contains('包月') ||
        lower.contains('monthly') ||
        lower.contains('/month')) {
      cycleUnit = 'month';
      cycleCount = 1;
    }

    final isTrial = lower.contains('trial') || lower.contains('试用');
    final subType = isTrial ? 'trial' : 'recurring';

    // 4. Infer date if present (YYYY-MM-DD or YYYY/MM/DD).
    DateTime? parsedDate;
    final dateMatch = RegExp(r'(20[2-3][0-9])[-/年](\d{1,2})[-/月](\d{1,2})')
        .firstMatch(text);
    if (dateMatch != null) {
      final y = int.tryParse(dateMatch.group(1)!);
      final m = int.tryParse(dateMatch.group(2)!);
      final d = int.tryParse(dateMatch.group(3)!);
      if (y != null && m != null && d != null) {
        parsedDate = DateTime(y, m, d);
      }
    }

    final start = parsedDate ?? today;
    final next = BillingCalculator.advanceBillingDate(
      start,
      cycleUnit,
      cycleCount,
    );

    // 5. Infer service name.
    var name = matchedPlan != null && matchedPreset != null
        ? matchedPlan.resolvedName(matchedPreset.name)
        : (matchedPreset?.name ?? '');
    if (name.isEmpty) {
      final merchMatch = RegExp(
        r'(?:商户名称|收款方|商品说明|服务名称|receipt from|payment to|subscription to)[:：\s]*([^\n\r，,]{2,36})',
        caseSensitive: false,
      ).firstMatch(text);
      if (merchMatch != null) {
        name = merchMatch.group(1)!.trim();
      } else {
        final firstLine = text.split('\n').first.trim();
        name = firstLine.length > 32
            ? firstLine.substring(0, 32).trim()
            : firstLine;
      }
    }

    return ParsedSubscriptionDraft(
      name: name.isEmpty ? 'Subscription' : name,
      price: price,
      currency: currency,
      subscriptionType: subType,
      renewalMode: 'auto',
      billingCycleUnit: cycleUnit,
      billingCycleCount: cycleCount,
      startDate: AppDatabase.formatDate(start),
      nextBillingDate: AppDatabase.formatDate(next),
      trialEndDate: isTrial ? AppDatabase.formatDate(next) : null,
      url: matchedPreset?.url.isNotEmpty == true ? matchedPreset!.url : null,
      notes: text.length > 120 ? '${text.substring(0, 120)}...' : text,
      providerKey: matchedPreset?.key,
      iconName: matchedPreset?.icon ?? 'credit_card',
      brandColor: matchedPreset?.color ?? '#007AFF',
      categoryId:
          matchedPreset != null ? 'cat-${matchedPreset.category}' : null,
      confidence: matchedPreset != null ? 0.82 : 0.60,
      usedAi: false,
    );
  }

  static ParsedSubscriptionDraft _fromAiJson(
    Map<String, dynamic> j, {
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final rawName = (j['name'] as String?)?.trim() ?? 'Subscription';
    final matched = _matchPresetByName(rawName);

    final unit = _normalizeUnit((j['billing_cycle_unit'] as String?) ?? 'month');
    final count = ((j['billing_cycle_count'] as num?)?.toInt() ?? 1).clamp(1, 365);
    final subType = _normalizeType((j['subscription_type'] as String?) ?? 'recurring');
    final renewalMode =
        (j['renewal_mode'] as String?)?.toLowerCase() == 'manual'
            ? 'manual'
            : 'auto';

    final startStr = j['start_date'] as String?;
    var nextStr = j['next_billing_date'] as String?;
    final parsedStart = AppDatabase.parseDate(startStr) ??
        DateTime(refNow.year, refNow.month, refNow.day);
    if (subType != 'one_time' &&
        unit != 'once' &&
        AppDatabase.parseDate(nextStr) == null) {
      nextStr = AppDatabase.formatDate(
        BillingCalculator.advanceBillingDate(parsedStart, unit, count),
      );
    }

    return ParsedSubscriptionDraft(
      name: rawName,
      price: (j['price'] as num?)?.toDouble() ?? matched?.price ?? 0.0,
      renewalPrice: (j['renewal_price'] as num?)?.toDouble(),
      voucherAmount: (j['voucher_amount'] as num?)?.toDouble(),
      currency: _normCurrency((j['currency'] as String?) ?? matched?.currency ?? 'CNY'),
      subscriptionType: subType,
      renewalMode: renewalMode,
      billingCycleUnit: unit,
      billingCycleCount: count,
      startDate: AppDatabase.formatDate(parsedStart),
      nextBillingDate: nextStr,
      trialEndDate: j['trial_end_date'] as String?,
      url: (j['url'] as String?)?.trim().isNotEmpty == true
          ? (j['url'] as String).trim()
          : (matched?.url.isNotEmpty == true ? matched!.url : null),
      notes: j['notes'] as String?,
      providerKey: matched?.key,
      iconName: matched?.icon ?? 'credit_card',
      brandColor: matched?.color ?? '#007AFF',
      categoryId: matched != null ? 'cat-${matched.category}' : null,
      confidence: ((j['confidence'] as num?)?.toDouble() ?? 0.90).clamp(0.0, 1.0),
      usedAi: true,
    );
  }

  static ServicePreset? _matchPresetByName(String name) {
    final lower = name.toLowerCase();
    for (final p in PresetRepository.activePresets) {
      for (final plan in p.plans) {
        final planLower = plan.resolvedName(p.name).toLowerCase();
        if (lower.contains(planLower) || planLower.contains(lower)) {
          return p;
        }
      }
      final pLower = p.name.toLowerCase();
      if (lower.contains(pLower) ||
          pLower.contains(lower) ||
          lower.contains(p.key.toLowerCase())) {
        return p;
      }
    }
    return null;
  }

  static Map<String, String> _authHeaders(AiConfig config) {
    if (config.apiKey.trim().isEmpty) return const {};
    return {'Authorization': 'Bearer ${config.apiKey.trim()}'};
  }

  static String _extractMessageText(dynamic content) {
    if (content is String) return content;
    if (content is List) {
      return content
          .whereType<Map<String, dynamic>>()
          .map((e) => e['text']?.toString() ?? '')
          .join('\n');
    }
    return content?.toString() ?? '';
  }

  static Map<String, dynamic> _extractJsonObject(String raw) {
    var trimmed = raw.trim();
    // Strip markdown code fences if present.
    final fenceMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)```', caseSensitive: false)
            .firstMatch(trimmed);
    if (fenceMatch != null) {
      trimmed = fenceMatch.group(1)!.trim();
    }
    final firstBrace = trimmed.indexOf('{');
    final lastBrace = trimmed.lastIndexOf('}');
    if (firstBrace >= 0 && lastBrace > firstBrace) {
      trimmed = trimmed.substring(firstBrace, lastBrace + 1);
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('AI output was not a JSON object');
  }

  static String _normCurrency(String raw) {
    final u = raw.trim().toUpperCase();
    return u == 'RMB' ? 'CNY' : (u.isEmpty ? 'CNY' : u);
  }

  static String _symbolToCurrency(String sym) {
    switch (sym) {
      case '¥':
      case '￥':
        return 'CNY';
      case r'$':
      case r'US$':
        return 'USD';
      case '€':
        return 'EUR';
      case '£':
        return 'GBP';
      case r'HK$':
        return 'HKD';
      case 'JP¥':
        return 'JPY';
      case r'NT$':
        return 'TWD';
      case r'S$':
        return 'SGD';
      case r'A$':
        return 'AUD';
      case r'C$':
        return 'CAD';
      case '₩':
        return 'KRW';
      default:
        return 'CNY';
    }
  }

  static String _normalizeUnit(String u) {
    switch (u.trim().toLowerCase()) {
      case 'day':
      case 'week':
      case 'month':
      case 'year':
      case 'once':
        return u.trim().toLowerCase();
      default:
        return 'month';
    }
  }

  static String _normalizeType(String t) {
    switch (t.trim().toLowerCase()) {
      case 'recurring':
      case 'trial':
      case 'one_time':
        return t.trim().toLowerCase();
      default:
        return 'recurring';
    }
  }

  static String _shortError(String body) {
    final cleaned = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.length > 140 ? '${cleaned.substring(0, 140)}...' : cleaned;
  }
}
