import 'dart:convert';

import 'package:flutter/services.dart';

class PresetPlan {
  const PresetPlan({
    required this.label,
    required this.price,
    this.currency,
    this.unit,
    this.count,
    this.displayName,
  });

  factory PresetPlan.fromJson(Map<String, dynamic> json) {
    return PresetPlan(
      label: json['label'] as String,
      price: (json['price'] as num).toDouble(),
      currency: json['currency'] as String?,
      unit: json['unit'] as String?,
      count: (json['count'] as num?)?.toInt(),
      displayName:
          (json['displayName'] ?? json['display_name']) as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'price': price,
        if (currency != null) 'currency': currency,
        if (unit != null) 'unit': unit,
        if (count != null) 'count': count,
        if (displayName != null) 'displayName': displayName,
      };

  final String label;
  final double price;
  final String? currency;
  final String? unit;
  final int? count;
  final String? displayName;

  String resolvedName(String presetName) =>
      (displayName != null && displayName!.isNotEmpty)
          ? displayName!
          : '$presetName $label';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PresetPlan &&
        other.label == label &&
        other.price == price &&
        other.currency == currency &&
        other.unit == unit &&
        other.count == count &&
        other.displayName == displayName;
  }

  @override
  int get hashCode =>
      Object.hash(label, price, currency, unit, count, displayName);
}

class PresetCompanyInfo {
  const PresetCompanyInfo({
    required this.key,
    required this.zhName,
    required this.enName,
    required this.zhSortKey,
    required this.enSortKey,
  });

  factory PresetCompanyInfo.fromJson(String key, Map<String, dynamic> json) {
    final en = (json['en'] ?? json['enName'] ?? json['en_name'] ?? key)
        .toString()
        .trim();
    final zh = (json['zh'] ?? json['zhName'] ?? json['zh_name'] ?? en)
        .toString()
        .trim();
    final enSort = (json['en_sort'] ??
            json['enSortKey'] ??
            json['en_sort_key'] ??
            (en.isNotEmpty ? en : key))
        .toString()
        .trim();
    final zhSort = (json['zh_sort'] ??
            json['zhSortKey'] ??
            json['zh_sort_key'] ??
            (zh.isNotEmpty ? zh : enSort))
        .toString()
        .trim();
    return PresetCompanyInfo(
      key: key,
      zhName: zh.isNotEmpty ? zh : key,
      enName: en.isNotEmpty ? en : key,
      zhSortKey: zhSort.isNotEmpty ? zhSort : key,
      enSortKey: enSort.isNotEmpty ? enSort : key,
    );
  }

  final String key;
  final String zhName;
  final String enName;
  final String zhSortKey;
  final String enSortKey;

  Map<String, dynamic> toJson() => {
        'key': key,
        'zh': zhName,
        'en': enName,
        'zh_sort': zhSortKey,
        'en_sort': enSortKey,
      };

  String displayName(String langCode) =>
      langCode.startsWith('zh') ? zhName : enName;

  String sortKey(String langCode) =>
      langCode.startsWith('zh') ? zhSortKey : enSortKey;

  String initial(String langCode) {
    if (key == 'generic') return '#';
    final sk = sortKey(langCode).trim().toUpperCase();
    if (sk.isEmpty) return '#';
    final code = sk.codeUnitAt(0);
    if (code >= 65 && code <= 90) {
      return String.fromCharCode(code);
    }
    return '#';
  }
}

class CompanyPresetGroup {
  const CompanyPresetGroup({
    required this.companyKey,
    required this.displayName,
    required this.initial,
    required this.presets,
  });

  final String companyKey;
  final String displayName;
  final String initial;
  final List<ServicePreset> presets;
}

class ServicePreset {
  const ServicePreset({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.price,
    required this.currency,
    required this.unit,
    required this.count,
    required this.category,
    this.company = 'generic',
    this.url = '',
    this.iconUrl,
    this.aliases = const [],
    this.supportsStackedTiersOverride,
    this.suggestedTiers = const [],
    this.plans = const [],
  });

  factory ServicePreset.fromJson(Map<String, dynamic> json) {
    final rawSupportsStacked =
        json['supportsStackedTiers'] ?? json['supports_stacked_tiers'];
    return ServicePreset(
      key: json['key'] as String,
      name: json['name'] as String,
      icon: (json['icon'] as String?) ?? 'credit_card',
      color: (json['color'] as String?) ?? '#007AFF',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] as String?) ?? 'CNY',
      unit: (json['unit'] as String?) ?? 'month',
      count: (json['count'] as num?)?.toInt() ?? 1,
      category: (json['category'] as String?) ?? 'other',
      company: (json['company'] as String?) ?? 'generic',
      url: (json['url'] as String?) ?? '',
      iconUrl: (json['iconUrl'] ?? json['icon_url']) as String?,
      aliases: (json['aliases'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList(growable: false) ??
          const [],
      supportsStackedTiersOverride:
          rawSupportsStacked is bool ? rawSupportsStacked : null,
      suggestedTiers: (json['tiers'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
      plans: (json['plans'] as List?)
              ?.map((e) => PresetPlan.fromJson(e as Map<String, dynamic>))
              .toList(growable: false) ??
          const [],
    );
  }

  final String key;
  final String name;
  final String icon;
  final String color;
  final double price;
  final String currency;
  final String unit;
  final int count;
  final String category;
  final String company;
  final String url;
  final String? iconUrl;
  final List<String> aliases;
  final bool? supportsStackedTiersOverride;
  final List<String> suggestedTiers;
  final List<PresetPlan> plans;

  bool get supportsStackedTiers =>
      supportsStackedTiersOverride ?? suggestedTiers.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'icon': icon,
        'color': color,
        'price': price,
        'currency': currency,
        'unit': unit,
        'count': count,
        'category': category,
        'company': company,
        'url': url,
        if (iconUrl != null && iconUrl!.isNotEmpty) 'iconUrl': iconUrl,
        if (aliases.isNotEmpty) 'aliases': aliases,
        if (supportsStackedTiersOverride != null)
          'supportsStackedTiers': supportsStackedTiersOverride,
        if (suggestedTiers.isNotEmpty) 'tiers': suggestedTiers,
        if (plans.isNotEmpty)
          'plans': plans.map((p) => p.toJson()).toList(growable: false),
      };
}

class PresetRepository {
  PresetRepository._();

  static List<ServicePreset>? _cached;
  static List<ServicePreset> _activePresets = builtInPresets;
  static Map<String, PresetCompanyInfo> _activeCompanies = companyMeta;
  static List<(String key, String zhLabel, String enLabel)> _activeCategories =
      presetCategories;

  static List<ServicePreset> get activePresets => _activePresets;
  static Map<String, PresetCompanyInfo> get activeCompanies => _activeCompanies;
  static List<(String key, String zhLabel, String enLabel)>
      get activeCategories => _activeCategories;

  static void setActiveCatalog({
    required List<ServicePreset> presets,
    required Map<String, PresetCompanyInfo> companies,
    required List<(String key, String zhLabel, String enLabel)> categories,
  }) {
    _activePresets = List<ServicePreset>.unmodifiable(presets);
    _activeCompanies = Map<String, PresetCompanyInfo>.unmodifiable(companies);
    _activeCategories = List.unmodifiable(categories);
  }

  /// Legacy preset keys that were merged into multi-plan presets, mapped to
  /// `(targetKey, planIndex)`.
  static const Map<String, (String targetKey, int planIndex)> legacyKeyAliases =
      {
    'icloud_50': ('icloud', 0),
    'icloud_200': ('icloud', 1),
    'icloud_2tb': ('icloud', 2),
    'china_telecom_monthly': ('china_telecom', 0),
    'china_telecom_family': ('china_telecom', 1),
    'china_mobile_monthly': ('china_mobile', 0),
    'china_mobile_family': ('china_mobile', 1),
    'china_unicom_monthly': ('china_unicom', 0),
    'china_unicom_family': ('china_unicom', 1),
  };

  static ServicePreset? findByKey(List<ServicePreset> presets, String? key) {
    if (key == null || key.isEmpty) return null;
    for (final p in presets) {
      if (p.key == key) return p;
    }
    final alias = legacyKeyAliases[key];
    if (alias != null) {
      for (final p in presets) {
        if (p.key == alias.$1) return p;
      }
    }
    return null;
  }

  static int? findLegacyPlanIndex(String? key) {
    if (key == null) return null;
    return legacyKeyAliases[key]?.$2;
  }

  static int defaultPlanIndex(ServicePreset preset) {
    if (preset.plans.isEmpty) return -1;
    for (var i = 0; i < preset.plans.length; i++) {
      final plan = preset.plans[i];
      final unit = plan.unit ?? preset.unit;
      if ((plan.price - preset.price).abs() < 0.001 && unit == preset.unit) {
        return i;
      }
    }
    return 0;
  }

  /// Synchronous built-in presets so Add Subscription displays templates immediately on Frame 1.
  static const List<ServicePreset> builtInPresets = [
    ServicePreset(
      key: 'chatgpt',
      name: 'ChatGPT',
      icon: 'sparkles',
      color: '#10A37F',
      price: 20.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'openai',
      url: 'https://chatgpt.com',
      plans: [
        PresetPlan(label: 'Plus', price: 20.0, displayName: 'ChatGPT Plus'),
        PresetPlan(label: 'Pro', price: 200.0, displayName: 'ChatGPT Pro'),
        PresetPlan(label: 'Team', price: 25.0, displayName: 'ChatGPT Team'),
      ],
    ),
    ServicePreset(
      key: 'claude',
      name: 'Claude',
      icon: 'brain',
      color: '#D97757',
      price: 20.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'anthropic',
      url: 'https://claude.ai',
      plans: [
        PresetPlan(label: 'Pro', price: 20.0, displayName: 'Claude Pro'),
        PresetPlan(
            label: 'Max 5x', price: 100.0, displayName: 'Claude Max 5x'),
        PresetPlan(
            label: 'Max 20x', price: 200.0, displayName: 'Claude Max 20x'),
      ],
    ),
    ServicePreset(
      key: 'gemini',
      name: 'Google AI',
      icon: 'sparkles',
      color: '#4285F4',
      price: 199.0,
      currency: 'USD',
      unit: 'year',
      count: 1,
      category: 'ai',
      company: 'google',
      url: 'https://one.google.com',
      plans: [
        PresetPlan(
            label: 'AI Pro 月付',
            price: 19.99,
            unit: 'month',
            displayName: 'Google AI Pro'),
        PresetPlan(
            label: 'AI Pro 年付',
            price: 199.0,
            unit: 'year',
            displayName: 'Google AI Pro'),
        PresetPlan(
            label: 'AI Ultra',
            price: 249.99,
            unit: 'month',
            displayName: 'Google AI Ultra'),
      ],
    ),
    ServicePreset(
      key: 'cursor',
      name: 'Cursor',
      icon: 'code',
      color: '#1F2937',
      price: 20.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'cursor',
      url: 'https://cursor.com',
      plans: [
        PresetPlan(label: 'Pro', price: 20.0, displayName: 'Cursor Pro'),
        PresetPlan(label: 'Pro+', price: 60.0, displayName: 'Cursor Pro+'),
        PresetPlan(label: 'Ultra', price: 200.0, displayName: 'Cursor Ultra'),
      ],
    ),
    ServicePreset(
      key: 'copilot',
      name: 'GitHub Copilot',
      icon: 'code',
      color: '#24292F',
      price: 10.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'github',
      url: 'https://github.com/settings/copilot',
      plans: [
        PresetPlan(
            label: 'Pro', price: 10.0, displayName: 'GitHub Copilot Pro'),
        PresetPlan(
            label: 'Pro+', price: 39.0, displayName: 'GitHub Copilot Pro+'),
      ],
    ),
    ServicePreset(
      key: 'midjourney',
      name: 'Midjourney',
      icon: 'palette',
      color: '#5865F2',
      price: 10.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'midjourney',
      url: 'https://www.midjourney.com',
      plans: [
        PresetPlan(
            label: 'Basic', price: 10.0, displayName: 'Midjourney Basic'),
        PresetPlan(
            label: 'Standard', price: 30.0, displayName: 'Midjourney Standard'),
        PresetPlan(label: 'Pro', price: 60.0, displayName: 'Midjourney Pro'),
        PresetPlan(label: 'Mega', price: 120.0, displayName: 'Midjourney Mega'),
      ],
    ),
    ServicePreset(
      key: 'perplexity',
      name: 'Perplexity',
      icon: 'search',
      color: '#20808D',
      price: 20.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'perplexity',
      url: 'https://www.perplexity.ai',
      plans: [
        PresetPlan(label: 'Pro', price: 20.0, displayName: 'Perplexity Pro'),
        PresetPlan(label: 'Max', price: 200.0, displayName: 'Perplexity Max'),
      ],
    ),
    ServicePreset(
      key: 'deepseek',
      name: 'DeepSeek API / 会员',
      icon: 'sparkles',
      color: '#4D6BFE',
      price: 50.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'deepseek',
      url: 'https://www.deepseek.com',
    ),
    ServicePreset(
      key: 'kimi',
      name: 'Kimi 智能助手',
      icon: 'sparkles',
      color: '#1D1D1F',
      price: 49.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'moonshot',
      url: 'https://kimi.moonshot.cn',
    ),
    ServicePreset(
      key: 'doubao',
      name: '豆包 AI',
      icon: 'sparkles',
      color: '#3B82F6',
      price: 30.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'ai',
      company: 'bytedance',
      url: 'https://www.doubao.com',
    ),
    ServicePreset(
      key: 'notion',
      name: 'Notion',
      icon: 'doc',
      color: '#191919',
      price: 10.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'tools',
      company: 'notion',
      url: 'https://www.notion.so',
      plans: [
        PresetPlan(label: 'Plus', price: 10.0, displayName: 'Notion Plus'),
        PresetPlan(
            label: 'Business', price: 18.0, displayName: 'Notion Business'),
      ],
    ),
    ServicePreset(
      key: 'raycast',
      name: 'Raycast Pro',
      icon: 'bolt',
      color: '#FF6363',
      price: 8.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'tools',
      company: 'raycast',
      url: 'https://www.raycast.com',
    ),
    ServicePreset(
      key: 'setapp',
      name: 'Setapp',
      icon: 'apps',
      color: '#E5A93B',
      price: 9.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'tools',
      company: 'setapp',
      url: 'https://setapp.com',
    ),
    ServicePreset(
      key: 'wps',
      name: 'WPS',
      icon: 'doc',
      color: '#EB3323',
      price: 148.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'tools',
      company: 'kingsoft',
      url: 'https://vip.wps.cn',
      suggestedTiers: ['超级会员 Pro', '超级会员', 'WPS 会员'],
      plans: [
        PresetPlan(label: 'WPS 会员', price: 89.0, displayName: 'WPS 会员'),
        PresetPlan(label: '超级会员', price: 148.0, displayName: 'WPS 超级会员'),
        PresetPlan(
            label: '超级会员 Pro', price: 248.0, displayName: 'WPS 超级会员 Pro'),
      ],
    ),
    ServicePreset(
      key: 'feishu',
      name: '飞书个人版 / 会员',
      icon: 'apps',
      color: '#3370FF',
      price: 29.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'tools',
      company: 'bytedance',
      url: 'https://www.feishu.cn',
    ),
    ServicePreset(
      key: 'yuque',
      name: '语雀会员',
      icon: 'doc',
      color: '#00B96B',
      price: 99.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'tools',
      company: 'alibaba',
      url: 'https://www.yuque.com',
    ),
    ServicePreset(
      key: 'adobe_cc',
      name: 'Adobe Creative Cloud',
      icon: 'palette',
      color: '#FF0000',
      price: 59.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'tools',
      company: 'adobe',
      url: 'https://www.adobe.com',
    ),
    ServicePreset(
      key: '1password',
      name: '1Password',
      icon: 'lock',
      color: '#0572EC',
      price: 35.88,
      currency: 'USD',
      unit: 'year',
      count: 1,
      category: 'security',
      company: '1password',
      url: 'https://1password.com',
      plans: [
        PresetPlan(
            label: '个人版', price: 35.88, displayName: '1Password 个人版'),
        PresetPlan(
            label: '家庭版', price: 59.88, displayName: '1Password 家庭版'),
      ],
    ),
    ServicePreset(
      key: 'bitwarden',
      name: 'Bitwarden Premium',
      icon: 'lock',
      color: '#175DDC',
      price: 10.0,
      currency: 'USD',
      unit: 'year',
      count: 1,
      category: 'security',
      company: 'bitwarden',
      url: 'https://bitwarden.com',
    ),
    ServicePreset(
      key: 'proton',
      name: 'Proton',
      icon: 'lock',
      color: '#6D4AFF',
      price: 9.99,
      currency: 'EUR',
      unit: 'month',
      count: 1,
      category: 'security',
      company: 'proton',
      url: 'https://proton.me',
      plans: [
        PresetPlan(
            label: 'Mail Plus', price: 3.99, displayName: 'Proton Mail Plus'),
        PresetPlan(
            label: 'Unlimited', price: 9.99, displayName: 'Proton Unlimited'),
        PresetPlan(label: 'Duo', price: 14.99, displayName: 'Proton Duo'),
      ],
    ),
    ServicePreset(
      key: 'tailscale',
      name: 'Tailscale',
      icon: 'globe',
      color: '#4B5563',
      price: 0.0,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'security',
      company: 'tailscale',
      url: 'https://tailscale.com',
    ),
    ServicePreset(
      key: 'icloud',
      name: 'iCloud+',
      icon: 'cloud',
      color: '#007AFF',
      price: 6.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'apple',
      url: 'https://www.icloud.com',
      plans: [
        PresetPlan(label: '50GB', price: 6.0),
        PresetPlan(label: '200GB', price: 21.0),
        PresetPlan(label: '2TB', price: 68.0),
        PresetPlan(label: '6TB', price: 198.0),
        PresetPlan(label: '12TB', price: 398.0),
      ],
    ),
    ServicePreset(
      key: 'google_one',
      name: 'Google One',
      icon: 'cloud',
      color: '#34A853',
      price: 2.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'google',
      url: 'https://one.google.com',
      plans: [
        PresetPlan(label: '100GB', price: 1.99),
        PresetPlan(label: '200GB', price: 2.99),
        PresetPlan(label: '2TB', price: 9.99),
      ],
    ),
    ServicePreset(
      key: 'onedrive',
      name: 'Microsoft 365',
      icon: 'cloud',
      color: '#0078D4',
      price: 398.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'cloud',
      company: 'microsoft',
      url: 'https://www.microsoft.com',
      plans: [
        PresetPlan(
            label: '个人版', price: 398.0, displayName: 'Microsoft 365 个人版'),
        PresetPlan(
            label: '家庭版', price: 498.0, displayName: 'Microsoft 365 家庭版'),
      ],
    ),
    ServicePreset(
      key: 'baidu_pan',
      name: '百度网盘',
      icon: 'cloud',
      color: '#2979FF',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'baidu',
      url: 'https://pan.baidu.com',
      suggestedTiers: ['SVIP', 'VIP'],
      plans: [
        PresetPlan(label: 'VIP', price: 10.0, displayName: '百度网盘 VIP'),
        PresetPlan(label: 'SVIP', price: 25.0, displayName: '百度网盘 SVIP'),
        PresetPlan(
            label: 'SVIP 包年',
            price: 263.0,
            unit: 'year',
            displayName: '百度网盘 SVIP'),
      ],
    ),
    ServicePreset(
      key: 'quark_pan',
      name: '夸克网盘',
      icon: 'cloud',
      color: '#4F46E5',
      price: 20.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'alibaba',
      url: 'https://pan.quark.cn',
      suggestedTiers: ['SVIP', 'VIP'],
      plans: [
        PresetPlan(label: 'VIP', price: 10.0, displayName: '夸克网盘 VIP'),
        PresetPlan(label: 'SVIP', price: 20.0, displayName: '夸克网盘 SVIP'),
        PresetPlan(label: 'SVIP+', price: 30.0, displayName: '夸克网盘 SVIP+'),
      ],
    ),
    ServicePreset(
      key: 'aliyun_pan',
      name: '阿里云盘',
      icon: 'cloud',
      color: '#6366F1',
      price: 18.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'alibaba',
      url: 'https://www.alipan.com',
      plans: [
        PresetPlan(label: '会员', price: 18.0, displayName: '阿里云盘会员'),
        PresetPlan(label: '超级会员', price: 30.0, displayName: '阿里云盘超级会员'),
        PresetPlan(
            label: 'SVIP 包年',
            price: 288.0,
            unit: 'year',
            displayName: '阿里云盘超级会员'),
      ],
    ),
    ServicePreset(
      key: 'jianguoyun',
      name: '坚果云专业版',
      icon: 'cloud',
      color: '#3B82F6',
      price: 199.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'cloud',
      company: 'jianguoyun',
      url: 'https://www.jianguoyun.com',
    ),
    ServicePreset(
      key: 'dropbox',
      name: 'Dropbox',
      icon: 'cloud',
      color: '#0061FF',
      price: 11.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'cloud',
      company: 'dropbox',
      url: 'https://www.dropbox.com',
      plans: [
        PresetPlan(
            label: 'Plus 2TB', price: 11.99, displayName: 'Dropbox Plus'),
        PresetPlan(
            label: 'Essentials 3TB',
            price: 19.99,
            displayName: 'Dropbox Essentials'),
      ],
    ),
    ServicePreset(
      key: 'netflix',
      name: 'Netflix',
      icon: 'film',
      color: '#E50914',
      price: 93.0,
      currency: 'HKD',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'netflix',
      url: 'https://www.netflix.com',
      plans: [
        PresetPlan(label: '标准版', price: 78.0, displayName: 'Netflix 标准'),
        PresetPlan(label: '高级版 4K', price: 93.0, displayName: 'Netflix 高级'),
      ],
    ),
    ServicePreset(
      key: 'youtube',
      name: 'YouTube Premium',
      icon: 'play',
      color: '#FF0000',
      price: 13.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'google',
      url: 'https://www.youtube.com',
      plans: [
        PresetPlan(
            label: '个人版', price: 13.99, displayName: 'YouTube Premium'),
        PresetPlan(
            label: '家庭版', price: 22.99, displayName: 'YouTube Premium 家庭版'),
        PresetPlan(
            label: '学生版', price: 7.99, displayName: 'YouTube Premium 学生版'),
      ],
    ),
    ServicePreset(
      key: 'disney',
      name: 'Disney+',
      icon: 'film',
      color: '#113CCF',
      price: 73.0,
      currency: 'HKD',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'disney',
      url: 'https://www.disneyplus.com',
      plans: [
        PresetPlan(label: '标准版', price: 73.0, displayName: 'Disney+ 标准'),
        PresetPlan(label: '高级版 4K', price: 90.0, displayName: 'Disney+ 高级'),
      ],
    ),
    ServicePreset(
      key: 'apple_one',
      name: 'Apple One',
      icon: 'apps',
      color: '#1D1D1F',
      price: 19.95,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'apple',
      url: 'https://www.apple.com',
      plans: [
        PresetPlan(label: '个人版', price: 19.95),
        PresetPlan(label: '家庭版', price: 25.95),
        PresetPlan(label: 'Premier', price: 37.95),
      ],
    ),
    ServicePreset(
      key: 'bilibili',
      name: '哔哩哔哩',
      icon: 'tv',
      color: '#FB7299',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'bilibili',
      url: 'https://www.bilibili.com',
      suggestedTiers: ['电视大会员', '大会员'],
      plans: [
        PresetPlan(label: '大会员', price: 25.0, displayName: '哔哩哔哩大会员'),
        PresetPlan(
            label: '电视大会员', price: 35.0, displayName: '哔哩哔哩电视大会员'),
        PresetPlan(
            label: '年卡大会员',
            price: 148.0,
            unit: 'year',
            displayName: '哔哩哔哩大会员'),
      ],
    ),
    ServicePreset(
      key: 'iqiyi',
      name: '爱奇艺',
      icon: 'tv',
      color: '#00BE06',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'iqiyi',
      url: 'https://www.iqiyi.com',
      suggestedTiers: ['星钻 VIP', '白金 VIP', '黄金 VIP'],
      plans: [
        PresetPlan(label: '黄金 VIP', price: 25.0, displayName: '爱奇艺黄金VIP'),
        PresetPlan(label: '白金 VIP', price: 35.0, displayName: '爱奇艺白金VIP'),
        PresetPlan(label: '星钻 VIP', price: 45.0, displayName: '爱奇艺星钻VIP'),
      ],
    ),
    ServicePreset(
      key: 'tencent_video',
      name: '腾讯视频',
      icon: 'tv',
      color: '#FF6A00',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'tencent',
      url: 'https://v.qq.com',
      suggestedTiers: ['SVIP 家庭卡', 'SVIP', 'VIP'],
      plans: [
        PresetPlan(label: 'VIP', price: 25.0, displayName: '腾讯视频 VIP'),
        PresetPlan(label: 'SVIP', price: 35.0, displayName: '腾讯视频 SVIP'),
        PresetPlan(
            label: 'SVIP 家庭卡', price: 45.0, displayName: '腾讯视频 SVIP 家庭卡'),
      ],
    ),
    ServicePreset(
      key: 'youku',
      name: '优酷',
      icon: 'tv',
      color: '#00A0E9',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'alibaba',
      url: 'https://www.youku.com',
      suggestedTiers: ['SVIP', 'VIP'],
      plans: [
        PresetPlan(label: 'VIP', price: 25.0, displayName: '优酷 VIP'),
        PresetPlan(label: 'SVIP', price: 35.0, displayName: '优酷 SVIP'),
      ],
    ),
    ServicePreset(
      key: 'mango_tv',
      name: '芒果 TV',
      icon: 'tv',
      color: '#FF7013',
      price: 22.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'entertainment',
      company: 'mango_tv',
      url: 'https://www.mgtv.com',
      plans: [
        PresetPlan(
            label: 'PC移动影视会员', price: 22.0, displayName: '芒果 TV 会员'),
        PresetPlan(
            label: '全屏影视会员', price: 35.0, displayName: '芒果 TV 全屏会员'),
      ],
    ),
    ServicePreset(
      key: 'spotify',
      name: 'Spotify',
      icon: 'music',
      color: '#1DB954',
      price: 68.0,
      currency: 'HKD',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'spotify',
      url: 'https://www.spotify.com',
      plans: [
        PresetPlan(label: '个人版', price: 68.0, displayName: 'Spotify Premium'),
        PresetPlan(label: '双人版 Duo', price: 88.0, displayName: 'Spotify Duo'),
        PresetPlan(label: '家庭版', price: 108.0, displayName: 'Spotify Family'),
        PresetPlan(
            label: '学生版', price: 38.0, displayName: 'Spotify Student'),
      ],
    ),
    ServicePreset(
      key: 'apple_music',
      name: 'Apple Music',
      icon: 'music',
      color: '#FA243C',
      price: 11.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'apple',
      url: 'https://music.apple.com',
      plans: [
        PresetPlan(label: '个人版', price: 11.0, displayName: 'Apple Music'),
        PresetPlan(
            label: '家庭版', price: 17.0, displayName: 'Apple Music 家庭版'),
        PresetPlan(
            label: '学生版', price: 6.0, displayName: 'Apple Music 学生版'),
      ],
    ),
    ServicePreset(
      key: 'netease_music',
      name: '网易云音乐',
      icon: 'music',
      color: '#D43C33',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'netease',
      url: 'https://music.163.com',
      suggestedTiers: ['黑胶 SVIP', '黑胶 VIP'],
      plans: [
        PresetPlan(
            label: '黑胶 VIP', price: 15.0, displayName: '网易云音乐黑胶 VIP'),
        PresetPlan(
            label: '黑胶 SVIP', price: 28.0, displayName: '网易云音乐黑胶 SVIP'),
      ],
    ),
    ServicePreset(
      key: 'qq_music',
      name: 'QQ 音乐',
      icon: 'music',
      color: '#31C27C',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'tencent',
      url: 'https://y.qq.com',
      suggestedTiers: ['超级会员 SVIP', '绿钻豪华版'],
      plans: [
        PresetPlan(label: '绿钻豪华版', price: 15.0, displayName: 'QQ 音乐绿钻'),
        PresetPlan(
            label: '超级会员 SVIP',
            price: 30.0,
            displayName: 'QQ 音乐超级会员 SVIP'),
      ],
    ),
    ServicePreset(
      key: 'kugou_music',
      name: '酷狗音乐',
      icon: 'music',
      color: '#00A9FF',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'tencent',
      url: 'https://www.kugou.com',
      suggestedTiers: ['超级 VIP', '豪华 VIP'],
      plans: [
        PresetPlan(
            label: '豪华 VIP', price: 15.0, displayName: '酷狗音乐豪华 VIP'),
        PresetPlan(
            label: '超级 VIP', price: 30.0, displayName: '酷狗音乐超级 VIP'),
      ],
    ),
    ServicePreset(
      key: 'qishui_music',
      name: '汽水音乐 VIP',
      icon: 'music',
      color: '#16C79A',
      price: 8.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'bytedance',
      url: 'https://music.douyin.com',
    ),
    ServicePreset(
      key: 'weread',
      name: '微信读书付费会员',
      icon: 'book',
      color: '#07C160',
      price: 19.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'tencent',
      url: 'https://weread.qq.com',
    ),
    ServicePreset(
      key: 'qq_read',
      name: 'QQ 阅读会员',
      icon: 'book',
      color: '#1E88E5',
      price: 18.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'tencent',
      url: 'https://book.qq.com',
    ),
    ServicePreset(
      key: 'qidian_read',
      name: '起点读书会员',
      icon: 'book',
      color: '#D32F2F',
      price: 18.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'tencent',
      url: 'https://www.qidian.com',
    ),
    ServicePreset(
      key: 'ximalaya',
      name: '喜马拉雅 VIP',
      icon: 'music',
      color: '#F86442',
      price: 25.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'music-reading',
      company: 'ximalaya',
      url: 'https://www.ximalaya.com',
    ),
    ServicePreset(
      key: '88vip',
      name: '淘宝 88VIP',
      icon: 'bag',
      color: '#FF5000',
      price: 88.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'shopping',
      company: 'alibaba',
      url: 'https://www.taobao.com',
      plans: [
        PresetPlan(label: '生活卡', price: 88.0),
        PresetPlan(label: '购物卡', price: 88.0),
        PresetPlan(label: '全能卡', price: 168.0),
      ],
    ),
    ServicePreset(
      key: 'jd_plus',
      name: '京东 PLUS 会员',
      icon: 'bag',
      color: '#E1251B',
      price: 99.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'shopping',
      company: 'jd',
      url: 'https://www.jd.com',
    ),
    ServicePreset(
      key: 'hema_diamond',
      name: '盒马 X 会员',
      icon: 'bag',
      color: '#00A8FF',
      price: 658.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'shopping',
      company: 'alibaba',
      url: 'https://www.freshippo.com',
      suggestedTiers: ['钻石卡', '黄金卡'],
      plans: [
        PresetPlan(
            label: '黄金卡', price: 258.0, displayName: '盒马 X 会员 (黄金卡)'),
        PresetPlan(
            label: '钻石卡', price: 658.0, displayName: '盒马 X 会员 (钻石卡)'),
      ],
    ),
    ServicePreset(
      key: 'pdd_month_card',
      name: '拼多多省钱月卡',
      icon: 'bag',
      color: '#E02E24',
      price: 5.9,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'shopping',
      company: 'pinduoduo',
      url: 'https://www.pinduoduo.com',
    ),
    ServicePreset(
      key: 'amazon_prime',
      name: 'Amazon Prime',
      icon: 'bag',
      color: '#00A8E1',
      price: 14.99,
      currency: 'USD',
      unit: 'month',
      count: 1,
      category: 'shopping',
      company: 'amazon',
      url: 'https://www.amazon.com',
    ),
    ServicePreset(
      key: 'meituan',
      name: '美团神会员',
      icon: 'bag',
      color: '#FFC300',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'shopping',
      company: 'meituan',
      url: 'https://www.meituan.com',
    ),
    ServicePreset(
      key: 'eleme',
      name: '饿了么超级吃货卡',
      icon: 'bag',
      color: '#0091FF',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'shopping',
      company: 'alibaba',
      url: 'https://www.ele.me',
    ),
    ServicePreset(
      key: 'sams_club',
      name: '山姆会员商店',
      icon: 'bag',
      color: '#0067A0',
      price: 260.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'shopping',
      company: 'sams_club',
      url: 'https://www.samsclub.cn',
      plans: [
        PresetPlan(label: '普通会员', price: 260.0, displayName: '山姆会员商店'),
        PresetPlan(label: '卓越会员', price: 680.0, displayName: '山姆卓越会员'),
      ],
    ),
    ServicePreset(
      key: 'costco',
      name: 'Costco 开市客会员',
      icon: 'bag',
      color: '#E31837',
      price: 299.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'shopping',
      company: 'costco',
      url: 'https://www.costco.com.cn',
    ),
    ServicePreset(
      key: 'ps_plus',
      name: 'PlayStation Plus',
      icon: 'game',
      color: '#003087',
      price: 425.0,
      currency: 'HKD',
      unit: 'year',
      count: 1,
      category: 'gaming',
      company: 'sony',
      url: 'https://www.playstation.com',
      plans: [
        PresetPlan(
            label: '一档 基本', price: 425.0, displayName: 'PlayStation Plus 基本'),
        PresetPlan(
            label: '二档 升级', price: 705.0, displayName: 'PlayStation Plus 升级'),
        PresetPlan(
            label: '三档 高级', price: 820.0, displayName: 'PlayStation Plus 高级'),
      ],
    ),
    ServicePreset(
      key: 'xbox_gp',
      name: 'Xbox Game Pass',
      icon: 'game',
      color: '#107C10',
      price: 79.0,
      currency: 'HKD',
      unit: 'month',
      count: 1,
      category: 'gaming',
      company: 'microsoft',
      url: 'https://www.xbox.com',
      plans: [
        PresetPlan(
            label: 'Core', price: 49.0, displayName: 'Xbox Game Pass Core'),
        PresetPlan(label: 'PC', price: 49.0, displayName: 'PC Game Pass'),
        PresetPlan(
            label: 'Ultimate',
            price: 79.0,
            displayName: 'Xbox Game Pass Ultimate'),
      ],
    ),
    ServicePreset(
      key: 'nintendo',
      name: 'Nintendo Switch Online',
      icon: 'game',
      color: '#E60012',
      price: 155.0,
      currency: 'HKD',
      unit: 'year',
      count: 1,
      category: 'gaming',
      company: 'nintendo',
      url: 'https://www.nintendo.com',
      plans: [
        PresetPlan(label: '个人版', price: 155.0, displayName: 'NSO 个人版'),
        PresetPlan(label: '家庭版', price: 295.0, displayName: 'NSO 家庭版'),
        PresetPlan(label: '个人+扩充包', price: 325.0, displayName: 'NSO 个人+扩充包'),
        PresetPlan(label: '家庭+扩充包', price: 575.0, displayName: 'NSO 家庭+扩充包'),
      ],
    ),
    ServicePreset(
      key: 'uu_booster',
      name: '网易 UU 加速器',
      icon: 'bolt',
      color: '#22C55E',
      price: 30.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'gaming',
      company: 'netease',
      url: 'https://uu.163.com',
    ),
    ServicePreset(
      key: 'dnf_mobile_black_diamond',
      name: '地下城与勇士:起源 黑钻',
      icon: 'game',
      color: '#6D28D9',
      price: 30.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'gaming',
      company: 'tencent',
      url: 'https://mdnf.qq.com',
    ),
    ServicePreset(
      key: 'genshin_welkin',
      name: '原神 月卡 (空月祝福)',
      icon: 'game',
      color: '#3B82F6',
      price: 30.0,
      currency: 'CNY',
      unit: 'day',
      count: 30,
      category: 'gaming',
      company: 'mihoyo',
      url: 'https://ys.mihoyo.com',
    ),
    ServicePreset(
      key: 'hsr_express_pass',
      name: '崩坏：星穹铁道 列车补给凭证',
      icon: 'game',
      color: '#4F46E5',
      price: 30.0,
      currency: 'CNY',
      unit: 'day',
      count: 30,
      category: 'gaming',
      company: 'mihoyo',
      url: 'https://sr.mihoyo.com',
    ),
    ServicePreset(
      key: 'zzz_inter_knot',
      name: '绝区零 绳网会员',
      icon: 'game',
      color: '#F59E0B',
      price: 30.0,
      currency: 'CNY',
      unit: 'day',
      count: 30,
      category: 'gaming',
      company: 'mihoyo',
      url: 'https://zzz.mihoyo.com',
    ),
    ServicePreset(
      key: 'tencent_cvm',
      name: '腾讯云服务器 CVM',
      icon: 'server',
      color: '#0052D9',
      price: 68.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'network',
      company: 'tencent',
      url: 'https://cloud.tencent.com',
    ),
    ServicePreset(
      key: 'tencent_domain',
      name: '腾讯云域名 / DNSPod',
      icon: 'globe',
      color: '#0052D9',
      price: 55.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'network',
      company: 'tencent',
      url: 'https://www.dnspod.cn',
    ),
    ServicePreset(
      key: 'aliyun_ecs',
      name: '阿里云轻量服务器',
      icon: 'server',
      color: '#FF6A00',
      price: 68.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'network',
      company: 'alibaba',
      url: 'https://www.aliyun.com',
    ),
    ServicePreset(
      key: 'cloudflare_domain',
      name: 'Cloudflare 域名续费',
      icon: 'globe',
      color: '#F38020',
      price: 10.44,
      currency: 'USD',
      unit: 'year',
      count: 1,
      category: 'network',
      company: 'cloudflare',
      url: 'https://dash.cloudflare.com',
    ),
    ServicePreset(
      key: 'mobile_plan',
      name: '手机话费套餐',
      icon: 'phone',
      color: '#0EA5E9',
      price: 59.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'telecom',
      company: 'generic',
      url: '',
    ),
    ServicePreset(
      key: 'broadband',
      name: '家庭宽带',
      icon: 'wifi',
      color: '#0284C7',
      price: 100.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'telecom',
      company: 'generic',
      url: '',
    ),
    ServicePreset(
      key: 'china_telecom',
      name: '中国电信',
      icon: 'phone',
      color: '#0066B3',
      price: 59.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'telecom',
      company: 'china_telecom',
      url: 'https://www.189.cn',
      plans: [
        PresetPlan(
            label: '手机月租',
            price: 59.0,
            unit: 'month',
            displayName: '中国电信 手机月租'),
        PresetPlan(
            label: '家庭套餐 (包年)',
            price: 1299.0,
            unit: 'year',
            displayName: '中国电信 家庭套餐 (包年)'),
      ],
    ),
    ServicePreset(
      key: 'china_mobile',
      name: '中国移动',
      icon: 'phone',
      color: '#0085D0',
      price: 59.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'telecom',
      company: 'china_mobile',
      url: 'https://www.10086.cn',
      plans: [
        PresetPlan(
            label: '手机月租',
            price: 59.0,
            unit: 'month',
            displayName: '中国移动 手机月租'),
        PresetPlan(
            label: '家庭套餐 (包年)',
            price: 999.0,
            unit: 'year',
            displayName: '中国移动 家庭套餐 (包年)'),
      ],
    ),
    ServicePreset(
      key: 'china_unicom',
      name: '中国联通',
      icon: 'phone',
      color: '#E60012',
      price: 39.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'telecom',
      company: 'china_unicom',
      url: 'https://www.10010.com',
      plans: [
        PresetPlan(
            label: '手机月租',
            price: 39.0,
            unit: 'month',
            displayName: '中国联通 手机月租'),
        PresetPlan(
            label: '家庭套餐 (包年)',
            price: 999.0,
            unit: 'year',
            displayName: '中国联通 家庭套餐 (包年)'),
      ],
    ),
    ServicePreset(
      key: 'kfc_dashen',
      name: '肯德基 KFC 大神卡',
      icon: 'dining',
      color: '#E4002B',
      price: 38.0,
      currency: 'CNY',
      unit: 'month',
      count: 3,
      category: 'dining',
      company: 'kfc',
      url: 'https://www.kfc.com.cn',
    ),
    ServicePreset(
      key: 'mcdonalds_ohcard',
      name: '麦当劳 麦金卡',
      icon: 'dining',
      color: '#FFC72C',
      price: 29.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'dining',
      company: 'mcdonalds',
      url: 'https://www.mcdonalds.com.cn',
    ),
    ServicePreset(
      key: 'burger_king_card',
      name: '汉堡王 国王卡',
      icon: 'dining',
      color: '#D62300',
      price: 19.9,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'dining',
      company: 'burger_king',
      url: 'https://www.bkchina.cn',
    ),
    ServicePreset(
      key: 'pizzahut_card',
      name: '必胜客 尊享卡',
      icon: 'dining',
      color: '#C8102E',
      price: 99.0,
      currency: 'CNY',
      unit: 'year',
      count: 1,
      category: 'dining',
      company: 'pizzahut',
      url: 'https://www.pizzahut.com.cn',
    ),
    ServicePreset(
      key: 'luckin_coffee',
      name: '瑞幸咖啡 自由卡',
      icon: 'dining',
      color: '#0022AB',
      price: 9.9,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'dining',
      company: 'luckin',
      url: 'https://www.luckincoffee.com',
    ),
    ServicePreset(
      key: 'leo_fitness',
      name: '乐刻运动',
      icon: 'fitness',
      color: '#FF6B00',
      price: 199.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'fitness',
      company: 'leoao',
      url: 'https://www.leoao.com',
      suggestedTiers: ['全国通卡', '城市通卡', '单店月卡'],
      plans: [
        PresetPlan(
            label: '单店月卡', price: 159.0, displayName: '乐刻运动 单店月卡'),
        PresetPlan(
            label: '城市通卡', price: 199.0, displayName: '乐刻运动 城市通卡'),
        PresetPlan(
            label: '全国通卡', price: 299.0, displayName: '乐刻运动 全国通卡'),
      ],
    ),
    ServicePreset(
      key: 'keep',
      name: 'Keep 会员',
      icon: 'fitness',
      color: '#23B891',
      price: 19.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'fitness',
      company: 'keep',
      url: 'https://www.gotokeep.com',
    ),
    ServicePreset(
      key: 'xunji',
      name: '训记 Pro 会员',
      icon: 'fitness',
      color: '#111827',
      price: 18.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'fitness',
      company: 'xunji',
      url: 'https://xunjiapp.cn',
    ),
    ServicePreset(
      key: 'zhihu',
      name: '知乎盐选会员',
      icon: 'book',
      color: '#0066FF',
      price: 19.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'social',
      company: 'zhihu',
      url: 'https://www.zhihu.com',
    ),
    ServicePreset(
      key: 'hupu_vip',
      name: '虎扑会员',
      icon: 'social',
      color: '#C8161D',
      price: 18.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'social',
      company: 'hupu',
      url: 'https://www.hupu.com',
    ),
    ServicePreset(
      key: 'tieba_vip',
      name: '百度贴吧',
      icon: 'social',
      color: '#3385FF',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'social',
      company: 'baidu',
      url: 'https://tieba.baidu.com',
      suggestedTiers: ['超级会员', '皇冠会员'],
      plans: [
        PresetPlan(
            label: '超级会员', price: 15.0, displayName: '百度贴吧 超级会员'),
        PresetPlan(
            label: '皇冠会员', price: 25.0, displayName: '百度贴吧 皇冠会员'),
      ],
    ),
    ServicePreset(
      key: 'weibo_vip',
      name: '微博会员',
      icon: 'social',
      color: '#E6162D',
      price: 15.0,
      currency: 'CNY',
      unit: 'month',
      count: 1,
      category: 'social',
      company: 'weibo',
      url: 'https://weibo.com',
      suggestedTiers: ['SVIP', 'VVIP', 'VIP'],
      plans: [
        PresetPlan(label: 'VIP', price: 12.0, displayName: '微博 VIP'),
        PresetPlan(label: 'VVIP', price: 18.0, displayName: '微博 VVIP'),
        PresetPlan(label: 'SVIP', price: 25.0, displayName: '微博 SVIP'),
      ],
    ),
  ];

  static Future<List<ServicePreset>> loadAll() async {
    if (_cached != null) return _cached!;
    try {
      final raw = await rootBundle.loadString('assets/data/presets.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      final parsed = decoded
          .map((e) => ServicePreset.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      if (parsed.isNotEmpty) {
        _cached = parsed;
        return _cached!;
      }
    } catch (_) {}
    _cached = builtInPresets;
    return _cached!;
  }

  /// Featured categories shown in the collapsed single-row bar by default:
  /// AI, Shopping/E-commerce, Video/Streaming, Music & Reading.
  static const List<String> featuredCategoryKeys = [
    'ai',
    'shopping',
    'entertainment',
    'music-reading',
  ];

  /// Ordered preset categories with immediate bilingual fallback labels so
  /// Frame 1 renders category chips before Drift streams finish loading.
  static const List<(String key, String zhLabel, String enLabel)>
      presetCategories = [
    ('ai', 'AI 服务', 'AI Services'),
    ('shopping', '电商与生活会员', 'Shopping & Life'),
    ('entertainment', '视频与流媒体', 'Streaming'),
    ('music-reading', '音乐与阅读', 'Music & Reading'),
    ('cloud', '云存储与网盘', 'Cloud Storage'),
    ('tools', '效率与工具', 'Productivity'),
    ('gaming', '游戏与加速', 'Gaming'),
    ('security', '安全与隐私', 'Security'),
    ('network', '服务器与域名', 'Servers & Domains'),
    ('telecom', '通讯与宽带', 'Telecom'),
    ('dining', '餐饮与快餐', 'Dining'),
    ('fitness', '运动与健身', 'Fitness'),
    ('social', '社交与社区', 'Social'),
  ];

  static const Map<String, PresetCompanyInfo> companyMeta = {
    '1password': PresetCompanyInfo(
      key: '1password',
      zhName: '1Password',
      enName: '1Password',
      zhSortKey: '1password',
      enSortKey: '1password',
    ),
    'adobe': PresetCompanyInfo(
      key: 'adobe',
      zhName: 'Adobe',
      enName: 'Adobe',
      zhSortKey: 'adobe',
      enSortKey: 'adobe',
    ),
    'alibaba': PresetCompanyInfo(
      key: 'alibaba',
      zhName: '阿里巴巴',
      enName: 'Alibaba',
      zhSortKey: 'alibaba',
      enSortKey: 'alibaba',
    ),
    'amazon': PresetCompanyInfo(
      key: 'amazon',
      zhName: 'Amazon (亚马逊)',
      enName: 'Amazon',
      zhSortKey: 'amazon',
      enSortKey: 'amazon',
    ),
    'anthropic': PresetCompanyInfo(
      key: 'anthropic',
      zhName: 'Anthropic',
      enName: 'Anthropic',
      zhSortKey: 'anthropic',
      enSortKey: 'anthropic',
    ),
    'apple': PresetCompanyInfo(
      key: 'apple',
      zhName: 'Apple',
      enName: 'Apple',
      zhSortKey: 'apple',
      enSortKey: 'apple',
    ),
    'baidu': PresetCompanyInfo(
      key: 'baidu',
      zhName: '百度',
      enName: 'Baidu',
      zhSortKey: 'baidu',
      enSortKey: 'baidu',
    ),
    'bilibili': PresetCompanyInfo(
      key: 'bilibili',
      zhName: '哔哩哔哩 (B站)',
      enName: 'Bilibili',
      zhSortKey: 'bilibili',
      enSortKey: 'bilibili',
    ),
    'bitwarden': PresetCompanyInfo(
      key: 'bitwarden',
      zhName: 'Bitwarden',
      enName: 'Bitwarden',
      zhSortKey: 'bitwarden',
      enSortKey: 'bitwarden',
    ),
    'burger_king': PresetCompanyInfo(
      key: 'burger_king',
      zhName: '汉堡王',
      enName: 'Burger King',
      zhSortKey: 'hanbaowang',
      enSortKey: 'burgerking',
    ),
    'bytedance': PresetCompanyInfo(
      key: 'bytedance',
      zhName: '字节跳动',
      enName: 'ByteDance',
      zhSortKey: 'zijietiaodong',
      enSortKey: 'bytedance',
    ),
    'china_mobile': PresetCompanyInfo(
      key: 'china_mobile',
      zhName: '中国移动',
      enName: 'China Mobile',
      zhSortKey: 'zhongguoyidong',
      enSortKey: 'chinamobile',
    ),
    'china_telecom': PresetCompanyInfo(
      key: 'china_telecom',
      zhName: '中国电信',
      enName: 'China Telecom',
      zhSortKey: 'zhongguodianxin',
      enSortKey: 'chinatelecom',
    ),
    'china_unicom': PresetCompanyInfo(
      key: 'china_unicom',
      zhName: '中国联通',
      enName: 'China Unicom',
      zhSortKey: 'zhongguoliantong',
      enSortKey: 'chinaunicom',
    ),
    'cloudflare': PresetCompanyInfo(
      key: 'cloudflare',
      zhName: 'Cloudflare',
      enName: 'Cloudflare',
      zhSortKey: 'cloudflare',
      enSortKey: 'cloudflare',
    ),
    'costco': PresetCompanyInfo(
      key: 'costco',
      zhName: 'Costco 开市客',
      enName: 'Costco',
      zhSortKey: 'costco',
      enSortKey: 'costco',
    ),
    'cursor': PresetCompanyInfo(
      key: 'cursor',
      zhName: 'Cursor',
      enName: 'Cursor',
      zhSortKey: 'cursor',
      enSortKey: 'cursor',
    ),
    'deepseek': PresetCompanyInfo(
      key: 'deepseek',
      zhName: 'DeepSeek 深度求索',
      enName: 'DeepSeek',
      zhSortKey: 'deepseek',
      enSortKey: 'deepseek',
    ),
    'disney': PresetCompanyInfo(
      key: 'disney',
      zhName: 'Disney+ (迪士尼)',
      enName: 'Disney',
      zhSortKey: 'disney',
      enSortKey: 'disney',
    ),
    'dropbox': PresetCompanyInfo(
      key: 'dropbox',
      zhName: 'Dropbox',
      enName: 'Dropbox',
      zhSortKey: 'dropbox',
      enSortKey: 'dropbox',
    ),
    'github': PresetCompanyInfo(
      key: 'github',
      zhName: 'GitHub',
      enName: 'GitHub',
      zhSortKey: 'github',
      enSortKey: 'github',
    ),
    'google': PresetCompanyInfo(
      key: 'google',
      zhName: 'Google',
      enName: 'Google',
      zhSortKey: 'google',
      enSortKey: 'google',
    ),
    'hupu': PresetCompanyInfo(
      key: 'hupu',
      zhName: '虎扑',
      enName: 'Hupu',
      zhSortKey: 'hupu',
      enSortKey: 'hupu',
    ),
    'iqiyi': PresetCompanyInfo(
      key: 'iqiyi',
      zhName: '爱奇艺',
      enName: 'iQIYI',
      zhSortKey: 'aiqiyi',
      enSortKey: 'iqiyi',
    ),
    'jd': PresetCompanyInfo(
      key: 'jd',
      zhName: '京东',
      enName: 'JD.com',
      zhSortKey: 'jingdong',
      enSortKey: 'jd',
    ),
    'jianguoyun': PresetCompanyInfo(
      key: 'jianguoyun',
      zhName: '坚果云',
      enName: 'Jianguoyun',
      zhSortKey: 'jianguoyun',
      enSortKey: 'jianguoyun',
    ),
    'keep': PresetCompanyInfo(
      key: 'keep',
      zhName: 'Keep',
      enName: 'Keep',
      zhSortKey: 'keep',
      enSortKey: 'keep',
    ),
    'kfc': PresetCompanyInfo(
      key: 'kfc',
      zhName: '肯德基 KFC',
      enName: 'KFC',
      zhSortKey: 'kendeji',
      enSortKey: 'kfc',
    ),
    'kingsoft': PresetCompanyInfo(
      key: 'kingsoft',
      zhName: '金山办公 (WPS)',
      enName: 'Kingsoft (WPS)',
      zhSortKey: 'jinshanbangong',
      enSortKey: 'kingsoft',
    ),
    'leoao': PresetCompanyInfo(
      key: 'leoao',
      zhName: '乐刻运动',
      enName: 'Leoao Fitness',
      zhSortKey: 'lekeyundong',
      enSortKey: 'leoao',
    ),
    'luckin': PresetCompanyInfo(
      key: 'luckin',
      zhName: '瑞幸咖啡',
      enName: 'Luckin Coffee',
      zhSortKey: 'ruixingkafei',
      enSortKey: 'luckin',
    ),
    'mango_tv': PresetCompanyInfo(
      key: 'mango_tv',
      zhName: '芒果 TV',
      enName: 'Mango TV',
      zhSortKey: 'mangguotv',
      enSortKey: 'mangotv',
    ),
    'mcdonalds': PresetCompanyInfo(
      key: 'mcdonalds',
      zhName: '麦当劳',
      enName: "McDonald's",
      zhSortKey: 'maidanglao',
      enSortKey: 'mcdonalds',
    ),
    'meituan': PresetCompanyInfo(
      key: 'meituan',
      zhName: '美团',
      enName: 'Meituan',
      zhSortKey: 'meituan',
      enSortKey: 'meituan',
    ),
    'microsoft': PresetCompanyInfo(
      key: 'microsoft',
      zhName: '微软 (Microsoft)',
      enName: 'Microsoft',
      zhSortKey: 'weiruan',
      enSortKey: 'microsoft',
    ),
    'midjourney': PresetCompanyInfo(
      key: 'midjourney',
      zhName: 'Midjourney',
      enName: 'Midjourney',
      zhSortKey: 'midjourney',
      enSortKey: 'midjourney',
    ),
    'mihoyo': PresetCompanyInfo(
      key: 'mihoyo',
      zhName: '米哈游 (miHoYo)',
      enName: 'miHoYo',
      zhSortKey: 'mihoyo',
      enSortKey: 'mihoyo',
    ),
    'moonshot': PresetCompanyInfo(
      key: 'moonshot',
      zhName: '月之暗面 (Kimi)',
      enName: 'Moonshot AI',
      zhSortKey: 'yuezhianmian',
      enSortKey: 'moonshot',
    ),
    'netease': PresetCompanyInfo(
      key: 'netease',
      zhName: '网易',
      enName: 'NetEase',
      zhSortKey: 'wangyi',
      enSortKey: 'netease',
    ),
    'netflix': PresetCompanyInfo(
      key: 'netflix',
      zhName: 'Netflix',
      enName: 'Netflix',
      zhSortKey: 'netflix',
      enSortKey: 'netflix',
    ),
    'nintendo': PresetCompanyInfo(
      key: 'nintendo',
      zhName: '任天堂 (Nintendo)',
      enName: 'Nintendo',
      zhSortKey: 'rentiantang',
      enSortKey: 'nintendo',
    ),
    'notion': PresetCompanyInfo(
      key: 'notion',
      zhName: 'Notion',
      enName: 'Notion',
      zhSortKey: 'notion',
      enSortKey: 'notion',
    ),
    'openai': PresetCompanyInfo(
      key: 'openai',
      zhName: 'OpenAI',
      enName: 'OpenAI',
      zhSortKey: 'openai',
      enSortKey: 'openai',
    ),
    'perplexity': PresetCompanyInfo(
      key: 'perplexity',
      zhName: 'Perplexity',
      enName: 'Perplexity',
      zhSortKey: 'perplexity',
      enSortKey: 'perplexity',
    ),
    'pinduoduo': PresetCompanyInfo(
      key: 'pinduoduo',
      zhName: '拼多多',
      enName: 'Pinduoduo',
      zhSortKey: 'pinduoduo',
      enSortKey: 'pinduoduo',
    ),
    'pizzahut': PresetCompanyInfo(
      key: 'pizzahut',
      zhName: '必胜客',
      enName: 'Pizza Hut',
      zhSortKey: 'bishengke',
      enSortKey: 'pizzahut',
    ),
    'proton': PresetCompanyInfo(
      key: 'proton',
      zhName: 'Proton',
      enName: 'Proton',
      zhSortKey: 'proton',
      enSortKey: 'proton',
    ),
    'raycast': PresetCompanyInfo(
      key: 'raycast',
      zhName: 'Raycast',
      enName: 'Raycast',
      zhSortKey: 'raycast',
      enSortKey: 'raycast',
    ),
    'sams_club': PresetCompanyInfo(
      key: 'sams_club',
      zhName: '山姆会员商店',
      enName: "Sam's Club",
      zhSortKey: 'shanmu',
      enSortKey: 'samsclub',
    ),
    'setapp': PresetCompanyInfo(
      key: 'setapp',
      zhName: 'Setapp',
      enName: 'Setapp',
      zhSortKey: 'setapp',
      enSortKey: 'setapp',
    ),
    'sony': PresetCompanyInfo(
      key: 'sony',
      zhName: '索尼 (PlayStation)',
      enName: 'Sony PlayStation',
      zhSortKey: 'suoni',
      enSortKey: 'sony',
    ),
    'spotify': PresetCompanyInfo(
      key: 'spotify',
      zhName: 'Spotify',
      enName: 'Spotify',
      zhSortKey: 'spotify',
      enSortKey: 'spotify',
    ),
    'tailscale': PresetCompanyInfo(
      key: 'tailscale',
      zhName: 'Tailscale',
      enName: 'Tailscale',
      zhSortKey: 'tailscale',
      enSortKey: 'tailscale',
    ),
    'tencent': PresetCompanyInfo(
      key: 'tencent',
      zhName: '腾讯',
      enName: 'Tencent',
      zhSortKey: 'tengxun',
      enSortKey: 'tencent',
    ),
    'weibo': PresetCompanyInfo(
      key: 'weibo',
      zhName: '微博',
      enName: 'Weibo',
      zhSortKey: 'weibo',
      enSortKey: 'weibo',
    ),
    'ximalaya': PresetCompanyInfo(
      key: 'ximalaya',
      zhName: '喜马拉雅',
      enName: 'Ximalaya',
      zhSortKey: 'ximalaya',
      enSortKey: 'ximalaya',
    ),
    'xunji': PresetCompanyInfo(
      key: 'xunji',
      zhName: '训记',
      enName: 'Xunji',
      zhSortKey: 'xunji',
      enSortKey: 'xunji',
    ),
    'zhihu': PresetCompanyInfo(
      key: 'zhihu',
      zhName: '知乎',
      enName: 'Zhihu',
      zhSortKey: 'zhihu',
      enSortKey: 'zhihu',
    ),
    'generic': PresetCompanyInfo(
      key: 'generic',
      zhName: '通用模板',
      enName: 'General',
      zhSortKey: 'zzzz_generic',
      enSortKey: 'zzzz_generic',
    ),
  };

  /// Groups [presets] by company and sorts groups alphabetically according to
  /// [langCode]. Letters `A-Z` come first, followed by `#` (e.g. `1Password`),
  /// and `generic` (`通用模板` / `General`) is placed last.
  static List<CompanyPresetGroup> groupByCompany(
    List<ServicePreset> presets, {
    required String langCode,
    Map<String, PresetCompanyInfo>? companies,
  }) {
    final companyMap = companies ?? _activeCompanies;
    final buckets = <String, List<ServicePreset>>{};
    for (final p in presets) {
      buckets.putIfAbsent(p.company, () => []).add(p);
    }

    final entries = buckets.entries.toList();
    entries.sort((a, b) {
      if (a.key == 'generic' && b.key != 'generic') return 1;
      if (b.key == 'generic' && a.key != 'generic') return -1;

      final infoA = companyMap[a.key] ??
          companyMeta[a.key] ??
          PresetCompanyInfo(
            key: a.key,
            zhName: a.key,
            enName: a.key,
            zhSortKey: a.key,
            enSortKey: a.key,
          );
      final infoB = companyMap[b.key] ??
          companyMeta[b.key] ??
          PresetCompanyInfo(
            key: b.key,
            zhName: b.key,
            enName: b.key,
            zhSortKey: b.key,
            enSortKey: b.key,
          );

      final initA = infoA.initial(langCode);
      final initB = infoB.initial(langCode);
      final isLetterA = initA != '#';
      final isLetterB = initB != '#';
      if (isLetterA != isLetterB) {
        return isLetterA ? -1 : 1;
      }

      final skA = infoA.sortKey(langCode).toLowerCase();
      final skB = infoB.sortKey(langCode).toLowerCase();
      final bySortKey = skA.compareTo(skB);
      if (bySortKey != 0) return bySortKey;
      return infoA.displayName(langCode).compareTo(infoB.displayName(langCode));
    });

    return entries.map((e) {
      final info = companyMap[e.key] ??
          companyMeta[e.key] ??
          PresetCompanyInfo(
            key: e.key,
            zhName: e.key,
            enName: e.key,
            zhSortKey: e.key,
            enSortKey: e.key,
          );
      return CompanyPresetGroup(
        companyKey: e.key,
        displayName: info.displayName(langCode),
        initial: info.initial(langCode),
        presets: List<ServicePreset>.unmodifiable(e.value),
      );
    }).toList(growable: false);
  }

  static const Map<String, List<String>> presetAliases = {
    'chatgpt': ['gpt', 'openai', 'chatgpt', 'ai'],
    'claude': ['claude', 'anthropic'],
    'gemini': ['gemini', 'google', '谷歌'],
    'cursor': ['cursor', 'ide'],
    'copilot': ['github', 'copilot'],
    'midjourney': ['mj', 'midjourney', '绘图'],
    'perplexity': ['perplexity', 'pplx'],
    'deepseek': ['ds', '深度求索', 'deepseek'],
    'kimi': ['kimi', '月之暗面', 'moonshot'],
    'doubao': ['豆包', 'db', '字节', 'doubao'],
    'notion': ['notion', '笔记'],
    'raycast': ['raycast', 'rc'],
    'setapp': ['setapp'],
    'wps': ['wps', '金山', '办公'],
    'feishu': ['飞书', 'fs', 'feishu', 'lark'],
    'yuque': ['语雀', 'yq', 'yuque'],
    'adobe_cc': ['adobe', 'ps', 'cc', 'photoshop'],
    '1password': ['1p', '1password', '密码'],
    'bitwarden': ['bitwarden', 'bw', '密码'],
    'proton': ['proton', 'vpn', 'mail'],
    'tailscale': ['tailscale', 'ts', '组网'],
    'icloud': ['苹果', 'icloud', '云空间', 'apple', '50g', '200g', '2t', '2tb', '6tb', '12tb'],
    'google_one': ['google one', '谷歌网盘'],
    'onedrive': ['微软', 'office', '365', 'm365', 'onedrive', 'microsoft'],
    'baidu_pan': ['百度', '度盘', '网盘', 'bd', 'baidu'],
    'quark_pan': ['夸克', 'kk', '网盘', 'quark'],
    'aliyun_pan': ['阿里', '网盘', 'alipan', 'aliyun'],
    'jianguoyun': ['坚果云', 'jgy', 'webdav'],
    'dropbox': ['dropbox', 'dbx'],
    'netflix': ['netflix', 'nf', '奈飞', '网飞'],
    'youtube': ['youtube', 'yt', '油管', 'ytb'],
    'disney': ['disney', '迪士尼', 'd+'],
    'apple_one': ['apple one', '苹果全家桶'],
    'bilibili': ['b站', 'bili', 'blbl', '小破站', '哔哩哔哩', '大会员'],
    'iqiyi': ['爱奇艺', 'aqy', '奇异果', 'iqiyi'],
    'tencent_video': ['腾讯', 'tx', 'qq视频', 'vqq', '腾讯视频'],
    'youku': ['优酷', 'yk', '酷喵', 'youku'],
    'mango_tv': ['芒果', 'mgtv', 'mg'],
    'spotify': ['spotify', '声田'],
    'apple_music': ['apple music', 'am', '苹果音乐'],
    'netease_music': ['网易云', 'wyy', '云音乐', '163', '黑胶'],
    'qq_music': ['qq音乐', '绿钻', 'qqm', 'qq music'],
    'kugou_music': ['酷狗', 'kg', 'kugou'],
    'qishui_music': ['汽水', 'qs', '抖音音乐'],
    'weread': ['微信读书', 'wxds', '读书', 'weread'],
    'qq_read': ['qq阅读', '阅读'],
    'qidian_read': ['起点', 'qd', '小说', 'qidian'],
    'ximalaya': ['喜马拉雅', 'xmly', '听书'],
    '88vip': ['淘宝', 'tb', 'taobao', '天猫', '88vip'],
    'jd_plus': ['京东', 'jd', 'plus'],
    'hema_diamond': ['盒马', 'hm', 'hema', '钻石卡'],
    'pdd_month_card': ['拼多多', 'pdd', '月卡'],
    'amazon_prime': ['amazon', 'prime', '亚马逊'],
    'meituan': ['美团', 'mt', '外卖', '神会员'],
    'eleme': ['饿了么', 'elm', '外卖', '吃货卡'],
    'sams_club': ['山姆', 'sm', 'sams'],
    'costco': ['开市客', 'costco'],
    'ps_plus': ['ps', 'psn', 'playstation', '索尼'],
    'xbox_gp': ['xbox', 'xgp', 'game pass'],
    'nintendo': ['ns', 'switch', '任天堂', 'nso'],
    'uu_booster': ['uu', '加速器', '网易uu'],
    'dnf_mobile_black_diamond': ['地下城', 'dnf', '黑钻', '勇士'],
    'genshin_welkin': ['原神', 'ys', '月卡', '空月', 'mihoyo'],
    'hsr_express_pass': ['星铁', '崩铁', '崩坏', 'hsr', 'mihoyo'],
    'zzz_inter_knot': ['绝区零', 'zql', 'zzz', 'mihoyo'],
    'tencent_cvm': ['腾讯云', 'cvm', '服务器', 'txy'],
    'tencent_domain': ['腾讯云', 'dnspod', '域名'],
    'aliyun_ecs': ['阿里云', 'ecs', '服务器', 'aly'],
    'cloudflare_domain': ['cloudflare', 'cf', '域名'],
    'mobile_plan': ['话费', '手机套餐', '月租'],
    'broadband': ['宽带', '光纤', '家庭宽带'],
    'china_telecom': ['电信', 'dx', '189', '话费', '月租', '宽带', '家庭套餐'],
    'china_mobile': ['移动', 'yd', '10086', '话费', '月租', '宽带', '家庭套餐'],
    'china_unicom': ['联通', 'lt', '10010', '话费', '月租', '宽带', '家庭套餐'],
    'kfc_dashen': ['肯德基', 'kfc', '大神卡'],
    'mcdonalds_ohcard': ['麦当劳', 'mdl', '金拱门', '麦金卡', 'm记'],
    'burger_king_card': ['汉堡王', 'hbw', 'bk', '国王卡'],
    'pizzahut_card': ['必胜客', 'bsk', '尊享卡'],
    'luckin_coffee': ['瑞幸', 'rx', '咖啡', 'luckin', '生椰'],
    'leo_fitness': ['乐刻', 'lk', '健身'],
    'keep': ['keep', '健身'],
    'xunji': ['训记', 'xj', '健身'],
    'zhihu': ['知乎', 'zh', '盐选'],
    'hupu_vip': ['虎扑', 'hp', 'hupu'],
    'tieba_vip': ['贴吧', 'tb', '百度贴吧'],
    'weibo_vip': ['微博', 'wb', 'weibo'],
  };

  static String _compact(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s_\-:：/()（）.·+]+'), '');

  /// Subsequence tightness score in `0..60`, or `0` if [needle] is not an
  /// ordered subsequence of [haystack].
  static int _subsequenceScore(String needle, String haystack) {
    if (needle.length < 2 || haystack.isEmpty || needle.length > haystack.length) {
      return 0;
    }
    var ni = 0;
    var firstMatch = -1;
    var lastMatch = -1;
    for (var hi = 0; hi < haystack.length && ni < needle.length; hi++) {
      if (haystack.codeUnitAt(hi) == needle.codeUnitAt(ni)) {
        if (firstMatch < 0) firstMatch = hi;
        lastMatch = hi;
        ni++;
      }
    }
    if (ni < needle.length) return 0;
    final span = (lastMatch - firstMatch + 1).clamp(needle.length, 999);
    final compactness = (needle.length / span).clamp(0.0, 1.0);
    return 42 + (compactness * 18).round();
  }

  /// Ranks [presets] against [query] across service name, key, domain,
  /// company names, plan labels/names, and Chinese/English/Pinyin aliases,
  /// supporting multi-token & subsequence fuzzy matching.
  static List<ServicePreset> fuzzySearch(
    List<ServicePreset> presets,
    String query, {
    int limit = 8,
    Map<String, PresetCompanyInfo>? companies,
  }) {
    final companyMap = companies ?? _activeCompanies;
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return limit > 0 ? presets.take(limit).toList() : presets;
    }
    final qCompact = _compact(trimmed);
    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final scored = <({ServicePreset preset, int score, int index})>[];
    for (var i = 0; i < presets.length; i++) {
      final p = presets[i];
      final nameLower = p.name.toLowerCase();
      final keyLower = p.key.toLowerCase();
      final urlLower = p.url.toLowerCase();
      final aliases = presetAliases[p.key] ?? const <String>[];
      final companyInfo = companyMap[p.company] ?? companyMeta[p.company];
      final extraTerms = <String>[
        ...aliases,
        ...p.aliases,
        if (companyInfo != null) ...[
          companyInfo.zhName,
          companyInfo.enName,
        ],
        for (final plan in p.plans) ...[
          plan.label,
          plan.resolvedName(p.name),
        ],
      ];

      final nameCompact = _compact(nameLower);
      final keyCompact = _compact(keyLower);
      final urlCompact = _compact(urlLower);
      final extraLower = extraTerms.map((e) => e.toLowerCase()).toList();
      final extraCompacts = extraLower.map(_compact).toList();

      var bestScore = 0;

      // 1. Exact / prefix match
      if (nameLower == trimmed ||
          keyLower == trimmed ||
          extraLower.any((a) => a == trimmed) ||
          (qCompact.isNotEmpty &&
              (nameCompact == qCompact ||
                  keyCompact == qCompact ||
                  extraCompacts.any((a) => a == qCompact)))) {
        bestScore = 100;
      } else if (nameLower.startsWith(trimmed) ||
          keyLower.startsWith(trimmed) ||
          (qCompact.isNotEmpty &&
              (nameCompact.startsWith(qCompact) ||
                  keyCompact.startsWith(qCompact) ||
                  extraCompacts.any((a) => a.startsWith(qCompact))))) {
        bestScore = 92;
      }
      // 2. Direct substring match
      else if (nameLower.contains(trimmed) ||
          keyLower.contains(trimmed) ||
          urlLower.contains(trimmed) ||
          extraLower.any((a) => a.contains(trimmed)) ||
          (qCompact.isNotEmpty &&
              (nameCompact.contains(qCompact) ||
                  keyCompact.contains(qCompact) ||
                  urlCompact.contains(qCompact) ||
                  extraCompacts.any((a) => a.contains(qCompact))))) {
        bestScore = 80;
      }
      // 3. Multi-token AND match
      else if (tokens.length > 1) {
        final combined =
            '$nameLower $keyLower $urlLower ${extraLower.join(' ')}';
        if (tokens.every(combined.contains)) {
          bestScore = 72;
        }
      }

      // 4. Ordered character subsequence match (e.g. "cgpt" -> "ChatGPT", "qq绿" -> "QQ 音乐")
      if (bestScore == 0 && qCompact.length >= 2) {
        final candidates = [nameCompact, keyCompact, ...extraCompacts];
        for (final c in candidates) {
          final subScore = _subsequenceScore(qCompact, c);
          if (subScore > bestScore) {
            bestScore = subScore;
          }
        }
      }

      if (bestScore > 0) {
        scored.add((preset: p, score: bestScore, index: i));
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });

    if (limit > 0 && scored.length > limit) {
      return scored.take(limit).map((e) => e.preset).toList();
    }
    return scored.map((e) => e.preset).toList();
  }
}
