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
      expect(a.url, b.url);
      expect(a.suggestedTiers, b.suggestedTiers);
      expect(
        iconForName(a.icon),
        isNot(CupertinoIcons.creditcard_fill),
        reason: 'Preset ${a.key} has unmapped icon ${a.icon}',
      );
    }
  });

  test('all preset categories exist in seeded default categories and requested presets are present', () async {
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

    final presetKeys = PresetRepository.builtInPresets.map((p) => p.key).toSet();
    const expectedKeys = [
      'jd_plus',
      '88vip',
      'hema_diamond',
      'qq_music',
      'netease_music',
      'dnf_mobile_black_diamond',
      'genshin_welkin',
      'china_telecom_monthly',
      'china_telecom_family',
      'china_mobile_monthly',
      'china_mobile_family',
      'china_unicom_monthly',
      'china_unicom_family',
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
  });

  test('fuzzySearch matches aliases, domains, multi-tokens, and subsequences', () {
    const all = PresetRepository.builtInPresets;

    final bili = PresetRepository.fuzzySearch(all, 'b站');
    expect(bili.first.key, 'bilibili');

    final wyy = PresetRepository.fuzzySearch(all, 'wyy');
    expect(wyy.first.key, 'netease_music');

    final jd = PresetRepository.fuzzySearch(all, '京东');
    expect(jd.first.key, 'jd_plus');

    final subseq = PresetRepository.fuzzySearch(all, 'cgpt');
    expect(subseq.any((p) => p.key == 'chatgpt'), isTrue);

    final domain = PresetRepository.fuzzySearch(all, 'mihoyo');
    expect(domain.length, greaterThanOrEqualTo(3));

    final empty = PresetRepository.fuzzySearch(all, '', limit: 5);
    expect(empty.length, 5);
  });
}
