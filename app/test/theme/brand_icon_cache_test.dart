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

  test('BrandIconCache.candidateUrlsFor prioritizes apple-touch-icon.png before favicon.im', () {
    final urls = BrandIconCache.candidateUrlsFor(domain: 'example.com');
    expect(urls, [
      'https://example.com/apple-touch-icon.png',
      'https://favicon.im/example.com?larger=true',
      'https://www.google.com/s2/favicons?domain=example.com&sz=128',
      'https://example.com/favicon.ico',
    ]);

    final withExplicit = BrandIconCache.candidateUrlsFor(
      explicitUrl: 'https://cdn.example.com/logo.png',
      domain: 'example.com',
    );
    expect(withExplicit.first, 'https://cdn.example.com/logo.png');
    expect(
      withExplicit.indexOf('https://example.com/apple-touch-icon.png'),
      lessThan(withExplicit.indexOf('https://favicon.im/example.com?larger=true')),
    );
  });

  Future<Uint8List> buildTestPng(
    int size,
    void Function(ui.Canvas canvas, double s) paint,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    );
    paint(canvas, size.toDouble());
    final pic = recorder.endRecording();
    final img = await pic.toImage(size, size);
    final raw = await img.toByteData(format: ui.ImageByteFormat.png);
    pic.dispose();
    img.dispose();
    return raw!.buffer.asUint8List();
  }

  testWidgets('analyzeBrandIcon classifies opaque square, pre-rounded, solid circle, and cutout icons', (tester) async {
    late BrandIconFitInfo squareFit;
    late BrandIconFitInfo roundedFit;
    late BrandIconFitInfo circleFit;
    late BrandIconFitInfo cutoutFit;

    await tester.runAsync(() async {
      // 1. 32x32 opaque square
      final squareBytes = await buildTestPng(32, (canvas, s) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, s, s),
          ui.Paint()..color = const Color(0xFF1E88E5),
        );
      });
      squareFit = await analyzeBrandIcon(squareBytes);

      // 2. 32x32 pre-rounded squircle (transparent corners, r = 6)
      final roundedBytes = await buildTestPng(32, (canvas, s) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, s, s),
            const Radius.circular(6),
          ),
          ui.Paint()..color = const Color(0xFFE53935),
        );
      });
      roundedFit = await analyzeBrandIcon(roundedBytes);

      // 3. 48x48 solid circle badge
      final circleBytes = await buildTestPng(48, (canvas, s) {
        canvas.drawCircle(
          Offset(s / 2, s / 2),
          s / 2,
          ui.Paint()..color = const Color(0xFF00D065),
        );
      });
      circleFit = await analyzeBrandIcon(circleBytes);

      // 4. 32x32 small centered cutout logo (< 40% fill)
      final cutoutBytes = await buildTestPng(32, (canvas, s) {
        canvas.drawRect(
          Rect.fromLTWH(s * 0.25, s * 0.35, s * 0.5, s * 0.3),
          ui.Paint()..color = const Color(0xFF24292F),
        );
      });
      cutoutFit = await analyzeBrandIcon(cutoutBytes);
    });

    expect(squareFit.mode, BrandIconFillMode.fullBleed);
    expect(squareFit.backdropColor?.toARGB32(), 0xFF1E88E5);

    expect(roundedFit.mode, BrandIconFillMode.fullBleed);
    expect(roundedFit.backdropColor?.toARGB32(), 0xFFE53935);
    expect(roundedFit.cropScale, greaterThanOrEqualTo(1.0));

    expect(circleFit.mode, BrandIconFillMode.fullBleed);
    expect(circleFit.backdropColor?.toARGB32(), 0xFF00D065);

    expect(cutoutFit.mode, BrandIconFillMode.cutoutTile);
  });

  testWidgets('BrandSquircle renders 32x32 pre-rounded icon with BoxFit.cover and zero white padding', (tester) async {
    late Uint8List roundedBytes;
    await tester.runAsync(() async {
      roundedBytes = await buildTestPng(32, (canvas, s) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, s, s),
            const Radius.circular(6),
          ),
          ui.Paint()..color = const Color(0xFFE53935),
        );
      });
      await analyzeBrandIcon(roundedBytes);
    });

    BrandIconCache.instance.putMemoryForTest('www.qidian.com', roundedBytes);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandSquircle(
            iconName: 'book',
            brandColorHex: '#D32F2F',
            serviceUrl: 'https://www.qidian.com',
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.cover);

    final container = tester.widget<Container>(find.byType(Container).first);
    expect(container.padding, EdgeInsets.zero);
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color?.toARGB32(), 0xFFE53935);
  });
}
