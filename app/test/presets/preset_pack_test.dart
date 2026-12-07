import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isubscribe/core/presets/preset_pack.dart';
import 'package:isubscribe/core/presets/preset_repository.dart';
import 'package:isubscribe/core/presets/preset_source_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    PresetRepository.setActiveCatalog(
      presets: PresetRepository.builtInPresets,
      companies: PresetRepository.companyMeta,
      categories: PresetRepository.presetCategories,
    );
  });

  test('PresetPackParser parses v2 YAML pack with companies, categories, aliases, and plans', () {
    const yamlStr = '''
schema_version: 2
name: "Community Pack"
version: "2026.12"
description: "Extra design & SaaS tools"

companies:
  figma:
    zh: "Figma 设计"
    en: "Figma"
  linear:
    zh: "Linear"
    en: "Linear"

categories:
  - key: design
    zh: "设计与创意"
    en: "Design"

presets:
  - key: figma
    name: Figma
    company: figma
    category: design
    icon: palette
    icon_url: https://cdn.simpleicons.org/figma/F24E1E
    color: "#F24E1E"
    url: https://www.figma.com
    currency: USD
    unit: month
    count: 1
    price: 15.0
    supports_stacked_tiers: false
    aliases: [figma, 设计工具, ui]
    plans:
      - label: Pro
        price: 15.0
        display_name: Figma Professional
      - label: Org
        price: 45.0
        display_name: Figma Organization
''';

    final pack = PresetPackParser.parseString(yamlStr);
    expect(pack.schemaVersion, 2);
    expect(pack.name, 'Community Pack');
    expect(pack.version, '2026.12');
    expect(pack.companies['figma']?.zhName, 'Figma 设计');
    expect(pack.companies['linear']?.enName, 'Linear');
    expect(pack.categories.single.key, 'design');
    expect(pack.presets.length, 1);

    final figma = pack.presets.single;
    expect(figma.key, 'figma');
    expect(figma.iconUrl, 'https://cdn.simpleicons.org/figma/F24E1E');
    expect(figma.supportsStackedTiers, isFalse);
    expect(figma.aliases, ['figma', '设计工具', 'ui']);
    expect(figma.plans.length, 2);
    expect(figma.plans[0].displayName, 'Figma Professional');
  });

  test('PresetPackParser parses v1 bare JSON list and normalizes GitHub blob URLs', () {
    const jsonList = '''
[
  {
    "key": "Raycast",
    "name": "Raycast Pro",
    "price": 8,
    "currency": "USD",
    "unit": "month",
    "count": 1,
    "category": "tools"
  }
]
''';
    final pack = PresetPackParser.parseString(jsonList);
    expect(pack.schemaVersion, 1);
    expect(pack.presets.single.name, 'Raycast Pro');

    expect(
      PresetPackParser.normalizeRemoteUrl(
        'https://github.com/octocat/isubscribe-presets/blob/main/index.yaml',
      ),
      'https://raw.githubusercontent.com/octocat/isubscribe-presets/main/index.yaml',
    );
    expect(
      PresetPackParser.normalizeRemoteUrl(
        'https://cdn.jsdelivr.net/gh/octocat/isubscribe-presets@main/presets.yaml',
      ),
      'https://cdn.jsdelivr.net/gh/octocat/isubscribe-presets@main/presets.yaml',
    );
    expect(
      () => PresetPackParser.normalizeRemoteUrl('ftp://example.com/a.yaml'),
      throwsFormatException,
    );
  });

  test('supportsStackedTiers distinguishes Google/ChatGPT from Baidu/iQIYI', () {
    final builtIn = PresetRepository.builtInPresets;
    expect(
      PresetRepository.findByKey(builtIn, 'gemini')!.supportsStackedTiers,
      isFalse,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'google_one')!.supportsStackedTiers,
      isFalse,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'chatgpt')!.supportsStackedTiers,
      isFalse,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'icloud')!.supportsStackedTiers,
      isFalse,
    );

    expect(
      PresetRepository.findByKey(builtIn, 'baidu_pan')!.supportsStackedTiers,
      isTrue,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'iqiyi')!.supportsStackedTiers,
      isTrue,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'tencent_video')!.supportsStackedTiers,
      isTrue,
    );
    expect(
      PresetRepository.findByKey(builtIn, 'bilibili')!.supportsStackedTiers,
      isTrue,
    );
  });

  test('PresetSourceService fetches multi-file remote YAML pack with includes and UTF-8 Chinese', () async {
    final mockClient = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/index.yaml')) {
        return http.Response.bytes(
          utf8.encode('''
schema_version: 2
name: "全球 Top 500 模板"
version: "2.0.0"
includes:
  - companies/figma.yaml
  - companies/jetbrains.yaml
'''),
          200,
        );
      }
      if (path.endsWith('/companies/figma.yaml')) {
        return http.Response.bytes(
          utf8.encode('''
companies:
  figma:
    zh: "Figma 设计"
    en: "Figma"
presets:
  - key: figma
    name: Figma
    company: figma
    category: tools
    price: 15
    currency: USD
'''),
          200,
        );
      }
      if (path.endsWith('/companies/jetbrains.yaml')) {
        return http.Response.bytes(
          utf8.encode('''
companies:
  jetbrains:
    zh: "JetBrains"
    en: "JetBrains"
presets:
  - key: jetbrains_all
    name: JetBrains All Products
    company: jetbrains
    category: tools
    price: 289
    currency: USD
    unit: year
'''),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final pack = await PresetSourceService.fetchRemotePack(
      'https://github.com/demo/repo/blob/main/index.yaml',
      client: mockClient,
    );
    expect(pack.name, '全球 Top 500 模板');
    expect(pack.companies.keys, containsAll(['figma', 'jetbrains']));
    expect(pack.presets.map((p) => p.key), ['figma', 'jetbrains_all']);
  });

  test('PresetSourceService imports, overrides built-in, disables, and removes packs cleanly', () async {
    SharedPreferences.setMockInitialValues({});

    const customYaml = '''
schema_version: 2
name: "Custom Override Pack"
version: "1.1.0"
companies:
  raycast_co:
    zh: "Raycast Co"
    en: "Raycast Co"
presets:
  - key: raycast_custom
    name: Raycast Team
    company: raycast_co
    category: tools
    price: 12.0
    currency: USD
    aliases: [rc团队]
  - key: chatgpt
    name: ChatGPT
    company: openai
    category: ai
    price: 22.0
    currency: USD
''';

    final imported = await PresetSourceService.importLocalContent(
      content: customYaml,
      fileName: 'custom.yaml',
    );
    expect(imported.importedCount, 2);
    expect(imported.catalog.externalAddedCount, 1);
    expect(imported.catalog.externalUpdatedCount, 1);
    expect(
      imported.catalog.presets.length,
      PresetRepository.builtInPresets.length + 1,
    );

    final overriddenChatGpt = PresetRepository.findByKey(
      imported.catalog.presets,
      'chatgpt',
    );
    expect(overriddenChatGpt?.price, 22.0);

    // Search matches new alias and company
    final searchRes = PresetRepository.fuzzySearch(
      imported.catalog.presets,
      'rc团队',
      companies: imported.catalog.companies,
    );
    expect(searchRes.any((p) => p.key == 'raycast_custom'), isTrue);

    final groups = PresetRepository.groupByCompany(
      imported.catalog.presets,
      langCode: 'zh',
      companies: imported.catalog.companies,
    );
    expect(groups.any((g) => g.companyKey == 'raycast_co'), isTrue);

    // Disable restores built-in values
    final sourceId = imported.catalog.sources.single.id;
    final disabled = await PresetSourceService.toggleSource(sourceId, false);
    expect(disabled.presets.length, PresetRepository.builtInPresets.length);
    expect(
      PresetRepository.findByKey(disabled.presets, 'chatgpt')?.price,
      20.0,
    );

    // Remove cleans up source
    final removed = await PresetSourceService.removeSource(sourceId);
    expect(removed.sources, isEmpty);
  });

  test('sampleYamlTemplate and sibling iSubscribe-Presets repo parse cleanly in Dart PresetPackParser', () {
    final samplePack = PresetPackParser.parseString(
      PresetPackParser.sampleYamlTemplate(),
    );
    expect(samplePack.presets.length, 2);

    final registryDir = Directory('../../iSubscribe-Presets');
    if (!registryDir.existsSync()) return;

    final distYamlFile = File('../../iSubscribe-Presets/dist/presets.yaml');
    final indexYamlFile = File('../../iSubscribe-Presets/index.yaml');
    expect(distYamlFile.existsSync(), isTrue);
    expect(indexYamlFile.existsSync(), isTrue);

    final distPack = PresetPackParser.parseString(
      distYamlFile.readAsStringSync(),
    );
    expect(
      distPack.presets.length,
      greaterThanOrEqualTo(PresetRepository.builtInPresets.length),
    );
    for (final p in distPack.presets) {
      expect(
        distPack.companies.containsKey(p.company),
        isTrue,
        reason: 'dist/presets.yaml missing company ${p.company} for ${p.key}',
      );
    }

    final indexPack = PresetPackParser.parseString(
      indexYamlFile.readAsStringSync(),
    );
    expect(indexPack.includes, isNotEmpty);
    var totalIncludedPresets = 0;
    for (final relPath in indexPack.includes) {
      final subFile = File('../../iSubscribe-Presets/$relPath');
      expect(subFile.existsSync(), isTrue, reason: 'Missing $relPath');
      final subPack = PresetPackParser.parseString(
        subFile.readAsStringSync(),
        allowMetadataOnly: true,
      );
      totalIncludedPresets += subPack.presets.length;
    }
    expect(totalIncludedPresets, distPack.presets.length);
  });
}
