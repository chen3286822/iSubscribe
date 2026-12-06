import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/theme/brand_icon_cache.dart';
import 'package:isubscribe/core/theme/brand_icon_helper.dart';

void main() {
  setUp(() {
    BrandIconCache.instance.resetForTest();
  });

  test('canonicalCacheKey unifies preset serviceUrl and auto favicon.im iconUrl', () {
    final presetKey = BrandIconCache.canonicalCacheKey(
      serviceUrl: 'https://github.com/settings/copilot',
    );
    final formKey = BrandIconCache.canonicalCacheKey(
      iconUrl: BrandIconCache.defaultIconUrlForServiceUrl(
        'https://github.com/settings/copilot',
      ),
      serviceUrl: 'https://github.com/settings/copilot',
    );
    final faviconOnlyKey = BrandIconCache.canonicalCacheKey(
      iconUrl: 'https://favicon.im/github.com?larger=true',
    );
    final customExplicitKey = BrandIconCache.canonicalCacheKey(
      iconUrl: 'https://cdn.example.com/custom-logo.png',
      serviceUrl: 'https://example.com',
    );

    expect(presetKey, 'github.com');
    expect(formKey, 'github.com');
    expect(faviconOnlyKey, 'github.com');
    expect(customExplicitKey, 'https://cdn.example.com/custom-logo.png');
  });

  testWidgets('BrandSquircle widgets sharing canonical key sync immediately on cache update', (tester) async {
    // Valid 1x1 transparent PNG bytes (>= 32 bytes)
    final pngBytes = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              BrandSquircle(
                iconName: 'code',
                brandColorHex: '#24292F',
                serviceUrl: 'https://github.com/settings/copilot',
              ),
              BrandSquircle(
                iconName: 'code',
                brandColorHex: '#24292F',
                iconUrl: 'https://favicon.im/github.com?larger=true',
                serviceUrl: 'https://github.com/settings/copilot',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);

    BrandIconCache.instance.putMemoryForTest('github.com', pngBytes);
    await tester.pump();

    expect(find.byType(Image), findsNWidgets(2));
  });
}
