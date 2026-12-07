import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Center-crops and scales user-imported images into square PNG icons.
class CustomIconProcessor {
  const CustomIconProcessor._();

  /// Computes the largest centered square [ui.Rect] inside an image of [width] x [height].
  static ui.Rect computeCenterSquareCrop(int width, int height) {
    if (width <= 0 || height <= 0) {
      return ui.Rect.zero;
    }
    final side = math.min(width, height).toDouble();
    final left = (width - side) / 2.0;
    final top = (height - side) / 2.0;
    return ui.Rect.fromLTWH(left, top, side, side);
  }

  /// Decodes [rawBytes], center-crops to a square, scales to [targetSize]x[targetSize],
  /// and encodes the result as PNG bytes.
  static Future<Uint8List?> cropAndResizeToSquarePng(
    Uint8List rawBytes, {
    int targetSize = 160,
  }) async {
    if (rawBytes.isEmpty || targetSize <= 0) return null;
    ui.Codec? codec;
    ui.Image? srcImage;
    ui.Picture? picture;
    ui.Image? croppedImage;
    try {
      codec = await ui.instantiateImageCodec(rawBytes);
      final frame = await codec.getNextFrame();
      srcImage = frame.image;
      final srcRect = computeCenterSquareCrop(srcImage.width, srcImage.height);
      if (srcRect.isEmpty) return null;

      final dstRect = ui.Rect.fromLTWH(
        0,
        0,
        targetSize.toDouble(),
        targetSize.toDouble(),
      );
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, dstRect);
      final paint = ui.Paint()
        ..isAntiAlias = true
        ..filterQuality = ui.FilterQuality.high;
      canvas.drawImageRect(srcImage, srcRect, dstRect, paint);
      picture = recorder.endRecording();
      croppedImage = await picture.toImage(targetSize, targetSize);
      final byteData = await croppedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    } finally {
      croppedImage?.dispose();
      picture?.dispose();
      srcImage?.dispose();
      codec?.dispose();
    }
  }

  /// Processes [rawBytes] into a `data:image/png;base64,...` URI suitable for syncing.
  static Future<String?> processToDataUrl(
    Uint8List rawBytes, {
    int targetSize = 160,
  }) async {
    final png = await cropAndResizeToSquarePng(
      rawBytes,
      targetSize: targetSize,
    );
    if (png == null || png.isEmpty) return null;
    return 'data:image/png;base64,${base64Encode(png)}';
  }
}
