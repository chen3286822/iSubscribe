import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'preset_pack.dart';
import 'preset_repository.dart';

enum PresetSourceType { localFile, remoteUrl }

class PresetSource {
  const PresetSource({
    required this.id,
    required this.name,
    required this.type,
    this.url,
    this.enabled = true,
    this.version,
    this.description,
    this.presetCount = 0,
    this.lastUpdatedMs,
    this.lastError,
  });

  factory PresetSource.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String? ?? 'localFile';
    return PresetSource(
      id: json['id'] as String,
      name: json['name'] as String,
      type: rawType == 'remoteUrl'
          ? PresetSourceType.remoteUrl
          : PresetSourceType.localFile,
      url: json['url'] as String?,
      enabled: json['enabled'] as bool? ?? true,
      version: json['version'] as String?,
      description: json['description'] as String?,
      presetCount: (json['presetCount'] as num?)?.toInt() ?? 0,
      lastUpdatedMs: (json['lastUpdatedMs'] as num?)?.toInt(),
      lastError: json['lastError'] as String?,
    );
  }

  final String id;
  final String name;
  final PresetSourceType type;
  final String? url;
  final bool enabled;
  final String? version;
  final String? description;
  final int presetCount;
  final int? lastUpdatedMs;
  final String? lastError;

  PresetSource copyWith({
    String? name,
    String? url,
    bool? enabled,
    String? version,
    String? description,
    int? presetCount,
    int? lastUpdatedMs,
    String? lastError,
    bool clearError = false,
  }) {
    return PresetSource(
      id: id,
      name: name ?? this.name,
      type: type,
      url: url ?? this.url,
      enabled: enabled ?? this.enabled,
      version: version ?? this.version,
      description: description ?? this.description,
      presetCount: presetCount ?? this.presetCount,
      lastUpdatedMs: lastUpdatedMs ?? this.lastUpdatedMs,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        if (url != null) 'url': url,
        'enabled': enabled,
        if (version != null) 'version': version,
        if (description != null) 'description': description,
        'presetCount': presetCount,
        if (lastUpdatedMs != null) 'lastUpdatedMs': lastUpdatedMs,
        if (lastError != null) 'lastError': lastError,
      };
}

class PresetCatalog {
  const PresetCatalog({
    required this.presets,
    required this.companies,
    required this.categories,
    required this.sources,
    required this.builtInCount,
    required this.externalAddedCount,
    required this.externalUpdatedCount,
    this.isLoading = false,
  });

  factory PresetCatalog.builtInSync({bool isLoading = false}) {
    return PresetCatalog(
      presets: PresetRepository.activePresets,
      companies: PresetRepository.activeCompanies,
      categories: PresetRepository.activeCategories,
      sources: const [],
      builtInCount: PresetRepository.builtInPresets.length,
      externalAddedCount: 0,
      externalUpdatedCount: 0,
      isLoading: isLoading,
    );
  }

  final List<ServicePreset> presets;
  final Map<String, PresetCompanyInfo> companies;
  final List<(String key, String zhLabel, String enLabel)> categories;
  final List<PresetSource> sources;
  final int builtInCount;
  final int externalAddedCount;
  final int externalUpdatedCount;
  final bool isLoading;

  PresetCatalog copyWith({
    List<ServicePreset>? presets,
    Map<String, PresetCompanyInfo>? companies,
    List<(String key, String zhLabel, String enLabel)>? categories,
    List<PresetSource>? sources,
    int? builtInCount,
    int? externalAddedCount,
    int? externalUpdatedCount,
    bool? isLoading,
  }) {
    return PresetCatalog(
      presets: presets ?? this.presets,
      companies: companies ?? this.companies,
      categories: categories ?? this.categories,
      sources: sources ?? this.sources,
      builtInCount: builtInCount ?? this.builtInCount,
      externalAddedCount: externalAddedCount ?? this.externalAddedCount,
      externalUpdatedCount: externalUpdatedCount ?? this.externalUpdatedCount,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class PresetSourceService {
  PresetSourceService._();

  static const _sourcesMetaKey = 'preset_sources_meta_v1';
  static const _packCachePrefix = 'preset_pack_cache_v1_';
  static const _maxIncludes = 100;
  static const _includeBatchSize = 6;
  static const _uuid = Uuid();

  static Future<List<PresetSource>> loadSources() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sourcesMetaKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => PresetSource.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveSources(List<PresetSource> sources) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sourcesMetaKey,
      jsonEncode(sources.map((s) => s.toJson()).toList(growable: false)),
    );
  }

  static Future<PresetPack?> _loadCachedPack(String sourceId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_packCachePrefix$sourceId');
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return PresetPack.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveCachedPack(String sourceId, PresetPack pack) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_packCachePrefix$sourceId',
      jsonEncode(pack.toJson()),
    );
  }

  static Future<void> _deleteCachedPack(String sourceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_packCachePrefix$sourceId');
  }

  static Future<String> _fetchText(http.Client client, Uri uri) async {
    // jsDelivr 在部分网络环境下较慢/不稳定：依次尝试镜像域名，并放宽超时。
    final candidates = <Uri>[uri];
    if (uri.host == 'cdn.jsdelivr.net') {
      for (final host in ['fastly.jsdelivr.net', 'gcore.jsdelivr.net']) {
        candidates.add(uri.replace(host: host));
      }
      final m = RegExp(r'^/gh/([^/@]+)/([^/@]+)@([^/]+)/(.+)$')
          .firstMatch(uri.path);
      if (m != null) {
        candidates.add(Uri.parse(
          'https://raw.githubusercontent.com/${m[1]}/${m[2]}/${m[3]}/${m[4]}',
        ));
      }
    }

    Object? lastError;
    for (final u in candidates) {
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final res = await client
              .get(u, headers: {'Accept': 'text/yaml, application/json, */*'})
              .timeout(const Duration(seconds: 25));
          if (res.statusCode < 200 || res.statusCode >= 300) {
            throw Exception('HTTP ${res.statusCode} (${u.toString()})');
          }
          return utf8.decode(res.bodyBytes);
        } catch (e) {
          lastError = e;
        }
      }
    }
    throw lastError ?? Exception('Failed to fetch ${uri.toString()}');
  }

  /// Fetches a remote YAML/JSON preset pack and resolves up to 1 level of
  /// relative or absolute `includes:` references.
  static Future<PresetPack> fetchRemotePack(
    String rawUrl, {
    http.Client? client,
  }) async {
    final normalizedUrl = PresetPackParser.normalizeRemoteUrl(rawUrl);
    final rootUri = Uri.parse(normalizedUrl);
    final ownClient = client == null;
    final activeClient = client ?? http.Client();

    try {
      final rootBody = await _fetchText(activeClient, rootUri);
      final rootPack = PresetPackParser.parseString(rootBody);
      if (rootPack.includes.isEmpty) {
        return rootPack;
      }

      final mergedCompanies = <String, PresetCompanyInfo>{
        ...rootPack.companies,
      };
      final mergedCategories = <PresetCategoryInfo>[...rootPack.categories];
      final seenCategoryKeys = {for (final c in mergedCategories) c.key};
      final mergedPresets = <ServicePreset>[...rootPack.presets];

      final includeTargets = rootPack.includes.take(_maxIncludes).toList();
      for (var i = 0; i < includeTargets.length; i += _includeBatchSize) {
        final batch = includeTargets.sublist(
          i,
          (i + _includeBatchSize).clamp(0, includeTargets.length),
        );
        final subPacks = await Future.wait(
          batch.map((inc) async {
            final subUri = rootUri.resolve(inc);
            final subBody = await _fetchText(activeClient, subUri);
            return PresetPackParser.parseString(
              subBody,
              allowMetadataOnly: true,
            );
          }),
        );
        for (final sub in subPacks) {
          mergedCompanies.addAll(sub.companies);
          for (final cat in sub.categories) {
            if (seenCategoryKeys.add(cat.key)) {
              mergedCategories.add(cat);
            }
          }
          mergedPresets.addAll(sub.presets);
        }
      }

      return rootPack.copyWith(
        companies: mergedCompanies,
        categories: mergedCategories,
        presets: mergedPresets,
      );
    } finally {
      if (ownClient) activeClient.close();
    }
  }

  /// Pure merge function combining built-in presets with enabled external packs.
  static PresetCatalog mergeCatalog({
    required List<ServicePreset> builtIn,
    required List<PresetSource> sources,
    required Map<String, PresetPack> packsById,
  }) {
    final builtInKeys = {for (final p in builtIn) p.key};
    final mergedPresets = List<ServicePreset>.from(builtIn);
    final indexByKey = <String, int>{
      for (var i = 0; i < mergedPresets.length; i++) mergedPresets[i].key: i,
    };

    final mergedCompanies = <String, PresetCompanyInfo>{
      ...PresetRepository.companyMeta,
    };
    final mergedCategories = <(String, String, String)>[
      ...PresetRepository.presetCategories,
    ];
    final seenCatKeys = {for (final c in mergedCategories) c.$1};

    final addedKeys = <String>{};
    final updatedKeys = <String>{};

    for (final source in sources) {
      if (!source.enabled) continue;
      final pack = packsById[source.id];
      if (pack == null) continue;

      mergedCompanies.addAll(pack.companies);
      for (final cat in pack.categories) {
        if (seenCatKeys.add(cat.key)) {
          mergedCategories.add((cat.key, cat.zhLabel, cat.enLabel));
        }
      }
      for (final preset in pack.presets) {
        final existingIdx = indexByKey[preset.key];
        if (existingIdx != null) {
          mergedPresets[existingIdx] = preset;
          if (builtInKeys.contains(preset.key)) {
            updatedKeys.add(preset.key);
          }
        } else {
          indexByKey[preset.key] = mergedPresets.length;
          mergedPresets.add(preset);
          addedKeys.add(preset.key);
        }
      }
    }

    PresetRepository.setActiveCatalog(
      presets: mergedPresets,
      companies: mergedCompanies,
      categories: mergedCategories,
    );

    return PresetCatalog(
      presets: List<ServicePreset>.unmodifiable(mergedPresets),
      companies: Map<String, PresetCompanyInfo>.unmodifiable(mergedCompanies),
      categories: List.unmodifiable(mergedCategories),
      sources: List<PresetSource>.unmodifiable(sources),
      builtInCount: builtIn.length,
      externalAddedCount: addedKeys.length,
      externalUpdatedCount: updatedKeys.length,
    );
  }

  /// Loads built-in templates and merges all locally cached external sources.
  /// Never performs network requests.
  static Future<PresetCatalog> loadCatalog() async {
    final builtIn = await PresetRepository.loadAll();
    final sources = await loadSources();
    final packsById = <String, PresetPack>{};
    for (final source in sources) {
      final pack = await _loadCachedPack(source.id);
      if (pack != null) {
        packsById[source.id] = pack;
      }
    }
    return mergeCatalog(
      builtIn: builtIn,
      sources: sources,
      packsById: packsById,
    );
  }

  static Future<PresetCatalog> addRemoteSource({
    required String url,
    String? customName,
    http.Client? client,
  }) async {
    final normalizedUrl = PresetPackParser.normalizeRemoteUrl(url);
    final pack = await fetchRemotePack(normalizedUrl, client: client);
    final sources = List<PresetSource>.from(await loadSources());

    final derivedName = (customName != null && customName.trim().isNotEmpty)
        ? customName.trim()
        : (pack.name?.isNotEmpty == true
            ? pack.name!
            : Uri.parse(normalizedUrl).pathSegments.lastWhere(
                  (s) => s.isNotEmpty,
                  orElse: () => Uri.parse(normalizedUrl).host,
                ));

    final now = DateTime.now().millisecondsSinceEpoch;
    final existingIdx = sources.indexWhere(
      (s) => s.type == PresetSourceType.remoteUrl && s.url == normalizedUrl,
    );

    final String targetId;
    if (existingIdx >= 0) {
      targetId = sources[existingIdx].id;
      sources[existingIdx] = sources[existingIdx].copyWith(
        name: derivedName,
        enabled: true,
        version: pack.version,
        description: pack.description,
        presetCount: pack.presets.length,
        lastUpdatedMs: now,
        clearError: true,
      );
    } else {
      targetId = _uuid.v4();
      sources.add(
        PresetSource(
          id: targetId,
          name: derivedName,
          type: PresetSourceType.remoteUrl,
          url: normalizedUrl,
          enabled: true,
          version: pack.version,
          description: pack.description,
          presetCount: pack.presets.length,
          lastUpdatedMs: now,
        ),
      );
    }

    await _saveCachedPack(targetId, pack);
    await _saveSources(sources);
    return loadCatalog();
  }

  static Future<({PresetCatalog catalog, int importedCount})> importLocalContent({
    required String content,
    required String fileName,
  }) async {
    final pack = PresetPackParser.parseString(content);
    final sources = List<PresetSource>.from(await loadSources());
    final displayName = (pack.name?.isNotEmpty == true)
        ? pack.name!
        : fileName.replaceAll(RegExp(r'\.(ya?ml|json)$', caseSensitive: false), '');
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;

    sources.add(
      PresetSource(
        id: id,
        name: displayName.isNotEmpty ? displayName : fileName,
        type: PresetSourceType.localFile,
        enabled: true,
        version: pack.version,
        description: pack.description,
        presetCount: pack.presets.length,
        lastUpdatedMs: now,
      ),
    );

    await _saveCachedPack(id, pack);
    await _saveSources(sources);
    final catalog = await loadCatalog();
    return (catalog: catalog, importedCount: pack.presets.length);
  }

  static Future<PresetCatalog> refreshSource(
    String id, {
    http.Client? client,
  }) async {
    final sources = List<PresetSource>.from(await loadSources());
    final idx = sources.indexWhere((s) => s.id == id);
    if (idx < 0) return loadCatalog();

    final source = sources[idx];
    if (source.type != PresetSourceType.remoteUrl || source.url == null) {
      return loadCatalog();
    }

    try {
      final pack = await fetchRemotePack(source.url!, client: client);
      final now = DateTime.now().millisecondsSinceEpoch;
      sources[idx] = source.copyWith(
        name: pack.name?.isNotEmpty == true ? pack.name! : source.name,
        version: pack.version,
        description: pack.description,
        presetCount: pack.presets.length,
        lastUpdatedMs: now,
        clearError: true,
      );
      await _saveCachedPack(source.id, pack);
      await _saveSources(sources);
    } catch (e) {
      sources[idx] = source.copyWith(lastError: e.toString());
      await _saveSources(sources);
    }
    return loadCatalog();
  }

  static Future<({PresetCatalog catalog, int okCount, int failedCount})>
      refreshAllRemoteSources({http.Client? client}) async {
    final sources = List<PresetSource>.from(await loadSources());
    var okCount = 0;
    var failedCount = 0;

    for (var i = 0; i < sources.length; i++) {
      final source = sources[i];
      if (!source.enabled ||
          source.type != PresetSourceType.remoteUrl ||
          source.url == null) {
        continue;
      }
      try {
        final pack = await fetchRemotePack(source.url!, client: client);
        final now = DateTime.now().millisecondsSinceEpoch;
        sources[i] = source.copyWith(
          name: pack.name?.isNotEmpty == true ? pack.name! : source.name,
          version: pack.version,
          description: pack.description,
          presetCount: pack.presets.length,
          lastUpdatedMs: now,
          clearError: true,
        );
        await _saveCachedPack(source.id, pack);
        okCount++;
      } catch (e) {
        sources[i] = source.copyWith(lastError: e.toString());
        failedCount++;
      }
    }

    await _saveSources(sources);
    final catalog = await loadCatalog();
    return (catalog: catalog, okCount: okCount, failedCount: failedCount);
  }

  static Future<PresetCatalog> toggleSource(String id, bool enabled) async {
    final sources = List<PresetSource>.from(await loadSources());
    final idx = sources.indexWhere((s) => s.id == id);
    if (idx < 0) return loadCatalog();
    sources[idx] = sources[idx].copyWith(enabled: enabled);
    await _saveSources(sources);
    return loadCatalog();
  }

  static Future<PresetCatalog> removeSource(String id) async {
    final sources = List<PresetSource>.from(await loadSources())
      ..removeWhere((s) => s.id == id);
    await _saveSources(sources);
    await _deleteCachedPack(id);
    return loadCatalog();
  }
}

class PresetCatalogController extends Notifier<PresetCatalog> {
  @override
  PresetCatalog build() {
    Future.microtask(reload);
    return PresetCatalog.builtInSync(isLoading: true);
  }

  Future<void> reload() async {
    final catalog = await PresetSourceService.loadCatalog();
    if (ref.mounted) {
      state = catalog;
    }
  }

  Future<void> addRemoteSource({
    required String url,
    String? customName,
  }) async {
    final catalog = await PresetSourceService.addRemoteSource(
      url: url,
      customName: customName,
    );
    if (ref.mounted) {
      state = catalog;
    }
  }

  Future<int> importLocalContent({
    required String content,
    required String fileName,
  }) async {
    final res = await PresetSourceService.importLocalContent(
      content: content,
      fileName: fileName,
    );
    if (ref.mounted) {
      state = res.catalog;
    }
    return res.importedCount;
  }

  Future<void> refreshSource(String id) async {
    final catalog = await PresetSourceService.refreshSource(id);
    if (ref.mounted) {
      state = catalog;
    }
  }

  Future<({int okCount, int failedCount})> refreshAllRemoteSources() async {
    final res = await PresetSourceService.refreshAllRemoteSources();
    if (ref.mounted) {
      state = res.catalog;
    }
    return (okCount: res.okCount, failedCount: res.failedCount);
  }

  Future<void> toggleSource(String id, bool enabled) async {
    final catalog = await PresetSourceService.toggleSource(id, enabled);
    if (ref.mounted) {
      state = catalog;
    }
  }

  Future<void> removeSource(String id) async {
    final catalog = await PresetSourceService.removeSource(id);
    if (ref.mounted) {
      state = catalog;
    }
  }
}

final presetCatalogProvider =
    NotifierProvider<PresetCatalogController, PresetCatalog>(
  PresetCatalogController.new,
);
