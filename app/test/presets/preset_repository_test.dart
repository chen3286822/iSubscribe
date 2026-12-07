import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/core/presets/preset_repository.dart';
import 'package:isubscribe/core/theme/brand_icon_helper.dart';

void main() {
  test('presets.json matches PresetRepository.builtInPresets and uses valid icons & unique keys', () {
    final raw = File('assets/data/presets.json').readAsStringSync();
    final decoded = (jsonDecode(raw) as List<dynamic>)
        .map((e) => ServicePreset.fromJson(e as Map<String, dynamic>))
        .toList();

    final builtIn = PresetRepository.builtInPresets;
    expect(decoded.length, builtIn.length);

    final keys = <String>{};
    for (var i = 0; i < decoded.length; i++) {
      final a = decoded[i];
      final b = builtIn[i];

      expect(keys.add(a.key), isTrue, reason: 'Duplicate preset key: ${a.key}');
      expect(a.key, b.key);
      expect(a.name, b.name);
      expect(a.icon, b.icon);
      expect(a.color, b.color);
      expect(a.price, b.price);
      expect(a.currency, b.currency);
      expect(a.unit, b.unit);
      expect(a.count, b.count);
      expect(a.category, b.category);
      expect(a.company, b.company);
      expect(a.url, b.url);
      expect(a.suggestedTiers, b.suggestedTiers);
      expect(a.plans, b.plans);
      expect(
        PresetRepository.companyMeta.containsKey(a.company),
        isTrue,
        reason: 'Missing companyMeta entry for ${a.company} on preset ${a.key}',
      );
      expect(
        iconForName(a.icon),
        isNot(CupertinoIcons.creditcard_fill),
        reason: 'Preset ${a.key} has unmapped icon ${a.icon}',
      );
    }
  });

  test('all preset categories exist in seeded default categories and merged/requested presets are present', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    final cats = await db.getAllNonDeletedCategories();
    final catIds = cats.map((c) => c.id).toSet();

    for (final p in PresetRepository.builtInPresets) {
      expect(
        catIds.contains('cat-${p.category}'),
        isTrue,
        reason: 'Missing seeded category cat-${p.category} for preset ${p.key}',
      );
    }

    expect(
      PresetRepository.presetCategories.take(4).map((e) => e.$1).toList(),
      ['ai', 'shopping', 'entertainment', 'music-reading'],
    );

    final presetKeys = PresetRepository.builtInPresets.map((p) => p.key).toSet();
    const expectedKeys = [
      'icloud',
      'jd_plus',
      '88vip',
      'hema_diamond',
      'qq_music',
      'netease_music',
      'dnf_mobile_black_diamond',
      'genshin_welkin',
      'china_telecom',
      'china_mobile',
      'china_unicom',
      'leo_fitness',
      'keep',
      'xunji',
      'kfc_dashen',
      'mcdonalds_ohcard',
      'zhihu',
      'hupu_vip',
      'tieba_vip',
      'weibo_vip',
      'weread',
      'qq_read',
    ];
    for (final k in expectedKeys) {
      expect(presetKeys.contains(k), isTrue, reason: 'Missing requested preset: $k');
    }

    final icloud = PresetRepository.findByKey(PresetRepository.builtInPresets, 'icloud');
    expect(icloud, isNotNull);
    expect(icloud!.plans.map((p) => p.label).toList(), ['50GB', '200GB', '2TB', '6TB', '12TB']);

    final legacyIcloud = PresetRepository.findByKey(PresetRepository.builtInPresets, 'icloud_200');
    expect(legacyIcloud?.key, 'icloud');
    expect(PresetRepository.findLegacyPlanIndex('icloud_200'), 1);
  });

  test('groupByCompany sorts companies alphabetically for zh and en and places generic last', () {
    const all = PresetRepository.builtInPresets;

    for (final lang in ['zh', 'en']) {
      final groups = PresetRepository.groupByCompany(all, langCode: lang);
      expect(groups, isNotEmpty);
      expect(groups.last.companyKey, 'generic');

      final appleGroup = groups.firstWhere((g) => g.companyKey == 'apple');
      expect(
        appleGroup.presets.map((p) => p.key).toList(),
        containsAll(['icloud', 'apple_one', 'apple_music']),
      );

      final letterGroups = groups.where((g) => g.initial != '#').toList();
      for (var i = 1; i < letterGroups.length; i++) {
        final prevKey = PresetRepository.companyMeta[letterGroups[i - 1].companyKey]!
            .sortKey(lang)
            .toLowerCase();
        final currKey = PresetRepository.companyMeta[letterGroups[i].companyKey]!
            .sortKey(lang)
            .toLowerCase();
        expect(
          prevKey.compareTo(currKey) <= 0,
          isTrue,
          reason: 'Expected $prevKey <= $currKey in $lang mode',
        );
      }
    }
  });

  test('fuzzySearch matches aliases, domains, companies, plans, multi-tokens, and subsequences', () {
    const all = PresetRepository.builtInPresets;

    final bili = PresetRepository.fuzzySearch(all, 'b站');
    expect(bili.first.key, 'bilibili');

    final wyy = PresetRepository.fuzzySearch(all, 'wyy');
    expect(wyy.first.key, 'netease_music');

    final jd = PresetRepository.fuzzySearch(all, '京东');
    expect(jd.first.key, 'jd_plus');

    final apple = PresetRepository.fuzzySearch(all, 'apple');
    expect(apple.any((p) => p.key == 'icloud'), isTrue);

    final plan200 = PresetRepository.fuzzySearch(all, '200gb');
    expect(plan200.any((p) => p.key == 'icloud'), isTrue);

    final tencent = PresetRepository.fuzzySearch(all, '腾讯');
    expect(tencent.any((p) => p.key == 'tencent_video'), isTrue);

    final subseq = PresetRepository.fuzzySearch(all, 'cgpt');
    expect(subseq.any((p) => p.key == 'chatgpt'), isTrue);

    final domain = PresetRepository.fuzzySearch(all, 'mihoyo');
    expect(domain.length, greaterThanOrEqualTo(3));

    final empty = PresetRepository.fuzzySearch(all, '', limit: 5);
    expect(empty.length, 5);
  });
}
