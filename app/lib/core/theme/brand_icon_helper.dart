import 'dart:typed_data';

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

class _BrandSquircleState extends State<BrandSquircle> {
  Uint8List? _fetchedBytes;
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
      setState(() => _fetchedBytes = bytes);
    }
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
        setState(() => _fetchedBytes = bytes);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.parseHexColor(widget.brandColorHex);
    final isMicro = widget.size <= 24;
    final radius = BorderRadius.circular(widget.size * 0.27);
    final bytes = _fetchedBytes;
    final isCustomDataIcon = BrandIconCache.isDataImageUrl(widget.iconUrl);

    if (bytes != null) {
      return Container(
        width: widget.size,
        height: widget.size,
        padding: isCustomDataIcon
            ? EdgeInsets.zero
            : EdgeInsets.all(widget.size * (isMicro ? 0.08 : 0.14)),
        decoration: BoxDecoration(
          color: isCustomDataIcon ? bg : Colors.white,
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
          borderRadius: isCustomDataIcon
              ? radius
              : BorderRadius.circular(widget.size * 0.16),
          child: Image.memory(
            bytes,
            fit: isCustomDataIcon ? BoxFit.cover : BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              iconForName(widget.iconName),
              color: bg,
              size: widget.iconSize ?? widget.size * 0.56,
            ),
          ),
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
