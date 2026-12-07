import 'package:yaml/yaml.dart';

import 'preset_repository.dart';

class PresetCategoryInfo {
  const PresetCategoryInfo({
    required this.key,
    required this.zhLabel,
    required this.enLabel,
  });

  factory PresetCategoryInfo.fromJson(
    Map<String, dynamic> json, {
    String? fallbackKey,
  }) {
    final key = (json['key'] ?? fallbackKey ?? '').toString().trim();
    final en = (json['en'] ??
            json['enLabel'] ??
            json['en_label'] ??
            key)
        .toString()
        .trim();
    final zh = (json['zh'] ??
            json['zhLabel'] ??
            json['zh_label'] ??
            en)
        .toString()
        .trim();
    return PresetCategoryInfo(
      key: key,
      zhLabel: zh.isNotEmpty ? zh : key,
      enLabel: en.isNotEmpty ? en : key,
    );
  }

  final String key;
  final String zhLabel;
  final String enLabel;

  Map<String, dynamic> toJson() => {
        'key': key,
        'zh': zhLabel,
        'en': enLabel,
      };
}

class PresetPack {
  const PresetPack({
    this.schemaVersion = 2,
    this.name,
    this.version,
    this.updatedAt,
    this.description,
    this.companies = const {},
    this.categories = const [],
    this.presets = const [],
    this.includes = const [],
  });

  factory PresetPack.fromJson(Map<String, dynamic> json) {
    final companies = <String, PresetCompanyInfo>{};
    final rawCompanies = json['companies'];
    if (rawCompanies is Map) {
      for (final entry in rawCompanies.entries) {
        final key = entry.key.toString().trim();
        if (key.isEmpty || entry.value is! Map) continue;
        companies[key] = PresetCompanyInfo.fromJson(
          key,
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    } else if (rawCompanies is List) {
      for (final item in rawCompanies) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final key = (map['key'] ?? '').toString().trim();
        if (key.isEmpty) continue;
        companies[key] = PresetCompanyInfo.fromJson(key, map);
      }
    }

    final categories = <PresetCategoryInfo>[];
    final rawCategories = json['categories'];
    if (rawCategories is List) {
      for (final item in rawCategories) {
        if (item is! Map) continue;
        final cat = PresetCategoryInfo.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (cat.key.isNotEmpty) categories.add(cat);
      }
    } else if (rawCategories is Map) {
      for (final entry in rawCategories.entries) {
        final key = entry.key.toString().trim();
        if (key.isEmpty || entry.value is! Map) continue;
        categories.add(
          PresetCategoryInfo.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
            fallbackKey: key,
          ),
        );
      }
    }

    final presets = <ServicePreset>[];
    final rawPresets = json['presets'] ?? json['services'];
    if (rawPresets is List) {
      for (final item in rawPresets) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final key = (map['key'] ?? '').toString().trim();
        final name = (map['name'] ?? '').toString().trim();
        if (key.isEmpty || name.isEmpty) continue;
        presets.add(ServicePreset.fromJson(map));
      }
    }

    final includes = <String>[];
    final rawIncludes = json['includes'];
    if (rawIncludes is List) {
      for (final item in rawIncludes) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) includes.add(s);
      }
    }

    return PresetPack(
      schemaVersion:
          (json['schema_version'] ?? json['schemaVersion'] as num?)?.toInt() ??
              2,
      name: (json['name'] as String?)?.trim(),
      version: (json['version']?.toString())?.trim(),
      updatedAt: (json['updated_at'] ?? json['updatedAt'])?.toString().trim(),
      description: (json['description'] as String?)?.trim(),
      companies: companies,
      categories: categories,
      presets: presets,
      includes: includes,
    );
  }

  final int schemaVersion;
  final String? name;
  final String? version;
  final String? updatedAt;
  final String? description;
  final Map<String, PresetCompanyInfo> companies;
  final List<PresetCategoryInfo> categories;
  final List<ServicePreset> presets;
  final List<String> includes;

  PresetPack copyWith({
    int? schemaVersion,
    String? name,
    String? version,
    String? updatedAt,
    String? description,
    Map<String, PresetCompanyInfo>? companies,
    List<PresetCategoryInfo>? categories,
    List<ServicePreset>? presets,
    List<String>? includes,
  }) {
    return PresetPack(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      name: name ?? this.name,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      description: description ?? this.description,
      companies: companies ?? this.companies,
      categories: categories ?? this.categories,
      presets: presets ?? this.presets,
      includes: includes ?? this.includes,
    );
  }

  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        if (name != null) 'name': name,
        if (version != null) 'version': version,
        if (updatedAt != null) 'updated_at': updatedAt,
        if (description != null) 'description': description,
        if (companies.isNotEmpty)
          'companies': {
            for (final entry in companies.entries)
              entry.key: entry.value.toJson(),
          },
        if (categories.isNotEmpty)
          'categories': categories.map((c) => c.toJson()).toList(growable: false),
        'presets': presets.map((p) => p.toJson()).toList(growable: false),
        if (includes.isNotEmpty) 'includes': includes,
      };
}

class PresetPackParser {
  PresetPackParser._();

  static dynamic _toPlain(dynamic value) {
    if (value is YamlMap) {
      return <String, dynamic>{
        for (final entry in value.entries)
          entry.key.toString(): _toPlain(entry.value),
      };
    }
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries)
          entry.key.toString(): _toPlain(entry.value),
      };
    }
    if (value is YamlList) {
      return value.map(_toPlain).toList(growable: false);
    }
    if (value is List) {
      return value.map(_toPlain).toList(growable: false);
    }
    return value;
  }

  /// Parses a `.yaml`, `.yml`, or `.json` preset pack string.
  ///
  /// Supports:
  /// - v1 bare array `[ { key: ..., name: ... }, ... ]`
  /// - v2 pack map `{ schema_version: 2, name: ..., companies: ..., presets: [...], includes: [...] }`
  static PresetPack parseString(
    String raw, {
    bool allowMetadataOnly = false,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Preset template content is empty');
    }

    final decoded = _toPlain(loadYaml(trimmed));
    if (decoded is List) {
      final presets = <ServicePreset>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final key = (item['key'] ?? '').toString().trim();
        final name = (item['name'] ?? '').toString().trim();
        if (key.isEmpty || name.isEmpty) continue;
        presets.add(ServicePreset.fromJson(item));
      }
      if (presets.isEmpty) {
        throw const FormatException('No valid preset items found in list');
      }
      return PresetPack(schemaVersion: 1, presets: presets);
    }

    if (decoded is Map<String, dynamic>) {
      final pack = PresetPack.fromJson(decoded);
      final hasEntries = pack.presets.isNotEmpty || pack.includes.isNotEmpty;
      final hasMeta = pack.companies.isNotEmpty || pack.categories.isNotEmpty;
      if (!hasEntries && !(allowMetadataOnly && hasMeta)) {
        throw const FormatException(
          'No presets or includes found in template pack',
        );
      }
      return pack;
    }

    throw const FormatException(
      'Unsupported template format: expected YAML/JSON object or list',
    );
  }

  /// Validates a remote feed URL and converts GitHub web `blob` links into
  /// `raw.githubusercontent.com` URLs automatically.
  static String normalizeRemoteUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw const FormatException('Please enter a valid http/https URL');
    }

    if (uri.host.toLowerCase() == 'github.com' &&
        uri.pathSegments.length >= 5 &&
        uri.pathSegments[2] == 'blob') {
      final owner = uri.pathSegments[0];
      final repo = uri.pathSegments[1];
      final rest = uri.pathSegments.sublist(3).join('/');
      return 'https://raw.githubusercontent.com/$owner/$repo/$rest';
    }

    return uri.toString();
  }

  static String sampleYamlTemplate() {
    return '''schema_version: 2
name: "我的扩展订阅模板库"
version: "1.0.0"
updated_at: "2026-12-07"
description: "支持单文件或通过 includes 拆分多个公司 YAML，可直接托管在 GitHub 供 iSubscribe 订阅"

companies:
  figma:
    zh: "Figma"
    en: "Figma"
    zh_sort: "figma"
    en_sort: "figma"
  linear:
    zh: "Linear"
    en: "Linear"

presets:
  - key: figma
    name: Figma
    company: figma
    category: tools
    icon: palette
    color: "#F24E1E"
    url: https://www.figma.com
    currency: USD
    unit: month
    count: 1
    price: 15.0
    supports_stacked_tiers: false
    aliases: [figma, 设计, ui]
    plans:
      - label: Professional
        price: 15.0
        display_name: Figma Professional
      - label: Organization
        price: 45.0
        display_name: Figma Organization

  - key: linear
    name: Linear
    company: linear
    category: tools
    icon: bolt
    color: "#5E6AD2"
    url: https://linear.app
    currency: USD
    unit: month
    count: 1
    price: 8.0
    aliases: [linear, issue, 项目管理]
    plans:
      - label: Basic
        price: 8.0
        display_name: Linear Basic
      - label: Business
        price: 14.0
        display_name: Linear Business
''';
  }
}
