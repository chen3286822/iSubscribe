import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/theme/brand_icon_cache.dart';
import 'package:isubscribe/core/theme/brand_icon_helper.dart';
import 'package:isubscribe/core/theme/custom_icon_processor.dart';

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

  testWidgets('data:image/ icons override serviceUrl key, decode synchronously, and use BoxFit.cover', (tester) async {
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
    final dataUrl = 'data:image/png;base64,${base64Encode(pngBytes)}';

    expect(BrandIconCache.isDataImageUrl(dataUrl), isTrue);
    expect(BrandIconCache.isDataImageUrl('https://example.com/a.png'), isFalse);

    final key = BrandIconCache.canonicalCacheKey(
      iconUrl: dataUrl,
      serviceUrl: 'https://example.com',
    );
    expect(key, startsWith('data_img:'));
    expect(
      BrandIconCache.instance.peekCached(
        iconUrl: dataUrl,
        serviceUrl: 'https://example.com',
      ),
      isNotNull,
    );

    BrandIconCache.instance.putMemoryForTest('github.com', pngBytes);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              BrandSquircle(
                iconName: 'apps',
                brandColorHex: '#007AFF',
                iconUrl: dataUrl,
                serviceUrl: 'https://example.com',
              ),
              const BrandSquircle(
                iconName: 'code',
                brandColorHex: '#24292F',
                serviceUrl: 'https://github.com',
              ),
            ],
          ),
        ),
      ),
    );

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images.length, 2);
    expect(images[0].fit, BoxFit.cover);
    expect(images[1].fit, BoxFit.contain);
  });

  test('CustomIconProcessor.computeCenterSquareCrop centers square for landscape, portrait, and square', () {
    expect(
      CustomIconProcessor.computeCenterSquareCrop(200, 100),
      const Rect.fromLTWH(50, 0, 100, 100),
    );
    expect(
      CustomIconProcessor.computeCenterSquareCrop(100, 200),
      const Rect.fromLTWH(0, 50, 100, 100),
    );
    expect(
      CustomIconProcessor.computeCenterSquareCrop(120, 120),
      const Rect.fromLTWH(0, 0, 120, 120),
    );
  });

  testWidgets('CustomIconProcessor.cropAndResizeToSquarePng produces square PNG of targetSize', (tester) async {
    Uint8List? outputPng;
    int? outWidth;
    int? outHeight;

    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, const Rect.fromLTWH(0, 0, 200, 100));
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 200, 100),
        ui.Paint()..color = const Color(0xFF007AFF),
      );
      final pic = recorder.endRecording();
      final src = await pic.toImage(200, 100);
      final rawData = await src.toByteData(format: ui.ImageByteFormat.png);
      pic.dispose();
      src.dispose();

      final rawBytes = rawData!.buffer.asUint8List();
      outputPng = await CustomIconProcessor.cropAndResizeToSquarePng(
        rawBytes,
        targetSize: 160,
      );
      if (outputPng != null) {
        final codec = await ui.instantiateImageCodec(outputPng!);
        final frame = await codec.getNextFrame();
        outWidth = frame.image.width;
        outHeight = frame.image.height;
        frame.image.dispose();
        codec.dispose();
      }
    });

    expect(outputPng, isNotNull);
    expect(outWidth, 160);
    expect(outHeight, 160);
  });
}
