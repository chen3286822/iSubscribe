import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/security/app_lock_service.dart';
import 'package:isubscribe/core/theme/brand_icon_cache.dart';

void main() {
  group('SecurityController salted PIN hashing', () {
    test('generates distinct random salts and verifies matching PIN', () {
      final hashA = SecurityController.hashPin('246810');
      final hashB = SecurityController.hashPin('246810');

      expect(hashA, startsWith('sha256\$'));
      expect(hashB, startsWith('sha256\$'));
      expect(hashA, isNot(equals(hashB)));
      expect(SecurityController.matchesStoredPin('246810', hashA), isTrue);
      expect(SecurityController.matchesStoredPin(' 246810 ', hashA), isTrue);
      expect(SecurityController.matchesStoredPin('123456', hashA), isFalse);
    });

    test('supports deterministic salt and legacy plaintext compatibility', () {
      final deterministic = SecurityController.hashPin(
        '9988',
        saltHex: '00112233445566778899aabbccddeeff',
      );
      expect(
        SecurityController.matchesStoredPin('9988', deterministic),
        isTrue,
      );
      expect(SecurityController.matchesStoredPin('9988', '9988'), isTrue);
      expect(SecurityController.matchesStoredPin('0000', '9988'), isFalse);
    });
  });

  group('BrandIconCache autoFetchEnabled toggle', () {
    tearDown(() {
      BrandIconCache.instance.autoFetchEnabled = true;
      BrandIconCache.instance.resetForTest();
    });

    test('skips remote resolution when autoFetchEnabled is false', () async {
      BrandIconCache.instance.resetForTest();
      expect(BrandIconCache.instance.autoFetchEnabled, isTrue);

      BrandIconCache.instance.autoFetchEnabled = false;
      expect(BrandIconCache.instance.autoFetchEnabled, isFalse);

      final uncached = await BrandIconCache.instance.resolveIcon(
        serviceUrl: 'https://example.com',
      );
      expect(uncached, isNull);

      final fakeBytes = Uint8List.fromList([1, 2, 3, 4]);
      BrandIconCache.instance.putMemoryForTest('example.com', fakeBytes);
      final cached = BrandIconCache.instance.peekCached(
        serviceUrl: 'https://example.com',
      );
      expect(cached, equals(fakeBytes));
    });
  });
}
