import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'brand_icon_cache.dart';

IconData iconForName(String name) {
  switch (name) {
    case 'sparkles':
      return CupertinoIcons.sparkles;
    case 'brain':
      return Icons.psychology_outlined;
    case 'code':
      return Icons.code_rounded;
    case 'palette':
      return Icons.palette_outlined;
    case 'search':
      return CupertinoIcons.search;
    case 'doc':
      return CupertinoIcons.doc_text;
    case 'lock':
      return CupertinoIcons.lock_shield;
    case 'bolt':
      return CupertinoIcons.bolt_fill;
    case 'apps':
      return CupertinoIcons.square_grid_2x2;
    case 'cloud':
      return CupertinoIcons.cloud_fill;
    case 'film':
      return CupertinoIcons.film;
    case 'play':
      return CupertinoIcons.play_circle_fill;
    case 'music':
      return CupertinoIcons.music_note_2;
    case 'tv':
      return CupertinoIcons.tv;
    case 'book':
      return CupertinoIcons.book;
    case 'bag':
      return CupertinoIcons.bag_fill;
    case 'game':
      return CupertinoIcons.game_controller;
    case 'server':
      return Icons.dns_outlined;
    case 'globe':
      return CupertinoIcons.globe;
    case 'phone':
      return CupertinoIcons.phone;
    case 'wifi':
      return CupertinoIcons.wifi;
    case 'fitness':
      return Icons.fitness_center;
    case 'dining':
      return Icons.fastfood_rounded;
    case 'social':
      return CupertinoIcons.chat_bubble_2_fill;
    case 'folder':
      return CupertinoIcons.folder;
    default:
      return CupertinoIcons.creditcard_fill;
  }
}

class BrandSquircle extends StatefulWidget {
  const BrandSquircle({
    super.key,
    required this.iconName,
    required this.brandColorHex,
    this.iconUrl,
    this.serviceUrl,
    this.size = 44,
    this.iconSize,
  });

  final String iconName;
  final String brandColorHex;
  final String? iconUrl;
  final String? serviceUrl;
  final double size;
  final double? iconSize;

  @override
  State<BrandSquircle> createState() => _BrandSquircleState();
}

enum BrandIconFillMode {
  /// Transparent/cutout logo: render centered on a white tile with padding.
  cutoutTile,

  /// Full-bleed square, pre-rounded squircle, or solid-color circular app icon:
  /// render edge-to-edge without white tile padding.
  fullBleed,
}

class BrandIconFitInfo {
  const BrandIconFitInfo({
    required this.mode,
    this.backdropColor,
    this.cropScale = 1.0,
    this.cropOffsetX = 0.0,
    this.cropOffsetY = 0.0,
  });

  static const BrandIconFitInfo cutout =
      BrandIconFitInfo(mode: BrandIconFillMode.cutoutTile);

  final BrandIconFillMode mode;
  final Color? backdropColor;
  final double cropScale;
  final double cropOffsetX;
  final double cropOffsetY;

  bool get isFullBleed => mode == BrandIconFillMode.fullBleed;
}

/// Classifies decoded brand icons into cutout logos vs. full-bleed app icons
/// (opaque squares, pre-rounded squircles, or solid-background circular badges)
/// so full-bleed app icons render edge-to-edge without a white border frame.
final Expando<BrandIconFitInfo> _iconFitCache =
    Expando<BrandIconFitInfo>('iconFit');

@visibleForTesting
Future<BrandIconFitInfo> analyzeBrandIcon(Uint8List bytes) async {
  final cached = _iconFitCache[bytes];
  if (cached != null) return cached;

  var result = BrandIconFitInfo.cutout;
  ui.Codec? codec;
  ui.Image? img;
  try {
    codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    img = frame.image;
    final w = img.width;
    final h = img.height;
    final ratio = h > 0 ? w / h : 0.0;
    if (w >= 16 && h >= 16 && ratio >= 0.85 && ratio <= 1.15) {
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data != null) {
        int rAt(int x, int y) {
          final cx = x.clamp(0, w - 1);
          final cy = y.clamp(0, h - 1);
          return data.getUint8((cy * w + cx) * 4);
        }

        int gAt(int x, int y) {
          final cx = x.clamp(0, w - 1);
          final cy = y.clamp(0, h - 1);
          return data.getUint8((cy * w + cx) * 4 + 1);
        }

        int bAt(int x, int y) {
          final cx = x.clamp(0, w - 1);
          final cy = y.clamp(0, h - 1);
          return data.getUint8((cy * w + cx) * 4 + 2);
        }

        int aAt(int x, int y) {
          final cx = x.clamp(0, w - 1);
          final cy = y.clamp(0, h - 1);
          return data.getUint8((cy * w + cx) * 4 + 3);
        }

        var minX = w;
        var minY = h;
        var maxX = -1;
        var maxY = -1;
        var opaqueCount = 0;

        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            if (aAt(x, y) >= 128) {
              opaqueCount++;
              if (x < minX) minX = x;
              if (y < minY) minY = y;
              if (x > maxX) maxX = x;
              if (y > maxY) maxY = y;
            }
          }
        }

        if (maxX >= minX && maxY >= minY) {
          final bw = maxX - minX + 1;
          final bh = maxY - minY + 1;
          final bRatio = bw / bh;
          final bFill = opaqueCount / (bw * bh);

          final m = (math.min(w, h) * 0.02).round().clamp(1, 4);
          final cornersOpaque = aAt(m, m) >= 240 &&
              aAt(w - 1 - m, m) >= 240 &&
              aAt(m, h - 1 - m) >= 240 &&
              aAt(w - 1 - m, h - 1 - m) >= 240;

          final bm = (math.min(bw, bh) * 0.06).round().clamp(1, 6);
          final edgePts = <(int, int)>[
            (minX + bw ~/ 2, minY + bm),
            (minX + bw ~/ 2, maxY - bm),
            (minX + bm, minY + bh ~/ 2),
            (maxX - bm, minY + bh ~/ 2),
          ];
          final edgeMidOpaque =
              edgePts.every((pt) => aAt(pt.$1, pt.$2) >= 220);

          var sumR = 0;
          var sumG = 0;
          var sumB = 0;
          for (final pt in edgePts) {
            sumR += rAt(pt.$1, pt.$2);
            sumG += gAt(pt.$1, pt.$2);
            sumB += bAt(pt.$1, pt.$2);
          }
          final avgEdgeColor = Color.fromARGB(
            255,
            sumR ~/ edgePts.length,
            sumG ~/ edgePts.length,
            sumB ~/ edgePts.length,
          );

          var maxEdgeDiff = 0;
          for (var i = 0; i < edgePts.length; i++) {
            for (var j = i + 1; j < edgePts.length; j++) {
              final p1 = edgePts[i];
              final p2 = edgePts[j];
              final diff = math.max(
                (rAt(p1.$1, p1.$2) - rAt(p2.$1, p2.$2)).abs(),
                math.max(
                  (gAt(p1.$1, p1.$2) - gAt(p2.$1, p2.$2)).abs(),
                  (bAt(p1.$1, p1.$2) - bAt(p2.$1, p2.$2)).abs(),
                ),
              );
              if (diff > maxEdgeDiff) maxEdgeDiff = diff;
            }
          }

          final q = (math.min(bw, bh) * 0.12).round().clamp(1, 16);
          final squircleCornersOpaque = aAt(minX + q, minY + q) >= 220 &&
              aAt(maxX - q, minY + q) >= 220 &&
              aAt(minX + q, maxY - q) >= 220 &&
              aAt(maxX - q, maxY - q) >= 220;

          final rawScale = math.max(w / bw, h / bh);
          final cx = (minX + maxX + 1) / 2.0;
          final cy = (minY + maxY + 1) / 2.0;
          final offsetX = (w / 2.0 - cx) / w;
          final offsetY = (h / 2.0 - cy) / h;

          if (cornersOpaque && bFill >= 0.85) {
            result = BrandIconFitInfo(
              mode: BrandIconFillMode.fullBleed,
              backdropColor: avgEdgeColor,
              cropScale: 1.0,
            );
          } else if (bRatio >= 0.88 &&
              bRatio <= 1.12 &&
              edgeMidOpaque &&
              squircleCornersOpaque &&
              bFill >= 0.85) {
            result = BrandIconFitInfo(
              mode: BrandIconFillMode.fullBleed,
              backdropColor: avgEdgeColor,
              cropScale: (rawScale * 1.02).clamp(1.0, 1.5),
              cropOffsetX: offsetX,
              cropOffsetY: offsetY,
            );
          } else if (bRatio >= 0.90 &&
              bRatio <= 1.10 &&
              edgeMidOpaque &&
              bFill >= 0.72 &&
              maxEdgeDiff <= 40) {
            result = BrandIconFitInfo(
              mode: BrandIconFillMode.fullBleed,
              backdropColor: avgEdgeColor,
              cropScale: rawScale.clamp(1.0, 1.5),
              cropOffsetX: offsetX,
              cropOffsetY: offsetY,
            );
          }
        }
      }
    }
  } catch (_) {} finally {
    img?.dispose();
    codec?.dispose();
  }
  _iconFitCache[bytes] = result;
  return result;
}

class _BrandSquircleState extends State<BrandSquircle> {
  Uint8List? _fetchedBytes;
  BrandIconFitInfo _fitInfo = BrandIconFitInfo.cutout;
  String? _activeKey;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    _syncKeyAndLoad();
  }

  @override
  void didUpdateWidget(covariant BrandSquircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.iconUrl != widget.iconUrl ||
        oldWidget.serviceUrl != widget.serviceUrl) {
      _syncKeyAndLoad();
    }
  }

  @override
  void dispose() {
    if (_activeKey != null) {
      BrandIconCache.instance.removeKeyListener(_activeKey!, _onCacheUpdated);
    }
    super.dispose();
  }

  void _onCacheUpdated() {
    if (!mounted) return;
    final bytes = BrandIconCache.instance.peekCached(
      iconUrl: widget.iconUrl,
      serviceUrl: widget.serviceUrl,
    );
    if (bytes != null && !identical(bytes, _fetchedBytes)) {
      setState(() {
        _fetchedBytes = bytes;
        _detectIconFit();
      });
    }
  }

  void _detectIconFit() {
    final bytes = _fetchedBytes;
    if (bytes == null) {
      _fitInfo = BrandIconFitInfo.cutout;
      return;
    }
    final cached = _iconFitCache[bytes];
    if (cached != null) {
      _fitInfo = cached;
      return;
    }
    _fitInfo = BrandIconFitInfo.cutout;
    analyzeBrandIcon(bytes).then((info) {
      if (mounted &&
          identical(bytes, _fetchedBytes) &&
          (info.mode != _fitInfo.mode ||
              info.backdropColor != _fitInfo.backdropColor ||
              info.cropScale != _fitInfo.cropScale)) {
        setState(() => _fitInfo = info);
      }
    });
  }

  void _syncKeyAndLoad() {
    final nextKey = BrandIconCache.canonicalCacheKey(
      iconUrl: widget.iconUrl,
      serviceUrl: widget.serviceUrl,
    );
    if (_activeKey != nextKey) {
      if (_activeKey != null) {
        BrandIconCache.instance.removeKeyListener(_activeKey!, _onCacheUpdated);
      }
      _activeKey = nextKey;
      if (_activeKey != null) {
        BrandIconCache.instance.addKeyListener(_activeKey!, _onCacheUpdated);
      }
    }

    _fetchedBytes = BrandIconCache.instance.peekCached(
      iconUrl: widget.iconUrl,
      serviceUrl: widget.serviceUrl,
    );
    _detectIconFit();
    _loadSeq++;
    if (_fetchedBytes == null && nextKey != null) {
      _loadIcon(_loadSeq);
    }
  }

  void _loadIcon(int seq) {
    BrandIconCache.instance
        .resolveIcon(iconUrl: widget.iconUrl, serviceUrl: widget.serviceUrl)
        .then((bytes) {
      if (mounted && seq == _loadSeq && bytes != null) {
        setState(() {
          _fetchedBytes = bytes;
          _detectIconFit();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.parseHexColor(widget.brandColorHex);
    final isMicro = widget.size <= 24;
    final radius = BorderRadius.circular(widget.size * 0.27);
    final bytes = _fetchedBytes;
    final isDataIcon = BrandIconCache.isDataImageUrl(widget.iconUrl);
    final isFullBleed = isDataIcon || _fitInfo.isFullBleed;
    final tileColor =
        isFullBleed ? (isDataIcon ? bg : (_fitInfo.backdropColor ?? bg)) : Colors.white;

    if (bytes != null) {
      Widget imageWidget = Image.memory(
        bytes,
        fit: isFullBleed ? BoxFit.cover : BoxFit.contain,
        filterQuality: isFullBleed ? FilterQuality.medium : FilterQuality.low,
        errorBuilder: (_, _, _) => Icon(
          iconForName(widget.iconName),
          color: bg,
          size: widget.iconSize ?? widget.size * 0.56,
        ),
      );

      if (isFullBleed &&
          !isDataIcon &&
          (_fitInfo.cropScale > 1.001 ||
              _fitInfo.cropOffsetX.abs() > 0.001 ||
              _fitInfo.cropOffsetY.abs() > 0.001)) {
        imageWidget = Transform.scale(
          scale: _fitInfo.cropScale,
          child: FractionalTranslation(
            translation: Offset(_fitInfo.cropOffsetX, _fitInfo.cropOffsetY),
            child: imageWidget,
          ),
        );
      }

      return Container(
        width: widget.size,
        height: widget.size,
        padding: isFullBleed
            ? EdgeInsets.zero
            : EdgeInsets.all(widget.size * (isMicro ? 0.08 : 0.14)),
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: radius,
          border: Border.all(
            color: const Color(0x18000000),
            width: isMicro ? 0.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: bg.withValues(alpha: isMicro ? 0.12 : 0.16),
              blurRadius: isMicro ? 2 : 8,
              offset: Offset(0, isMicro ? 1 : 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: isFullBleed
              ? radius
              : BorderRadius.circular(widget.size * 0.16),
          child: imageWidget,
        ),
      );
    }

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: isMicro ? 0.18 : 0.28),
            blurRadius: isMicro ? 2 : 10,
            offset: Offset(0, isMicro ? 1 : 4),
          ),
        ],
      ),
      child: Icon(
        iconForName(widget.iconName),
        color: Colors.white,
        size: widget.iconSize ?? widget.size * (isMicro ? 0.58 : 0.52),
      ),
    );
  }
}
