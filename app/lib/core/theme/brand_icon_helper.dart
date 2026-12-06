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

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  @override
  void didUpdateWidget(covariant BrandSquircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.iconUrl != widget.iconUrl ||
        oldWidget.serviceUrl != widget.serviceUrl) {
      _fetchedBytes = null;
      _loadIcon();
    }
  }

  void _loadIcon() {
    final hasSource =
        (widget.iconUrl != null && widget.iconUrl!.trim().isNotEmpty) ||
            BrandIconCache.extractDomain(widget.serviceUrl) != null;
    if (!hasSource) return;

    BrandIconCache.instance
        .resolveIcon(iconUrl: widget.iconUrl, serviceUrl: widget.serviceUrl)
        .then((bytes) {
      if (mounted && bytes != null) {
        setState(() => _fetchedBytes = bytes);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.parseHexColor(widget.brandColorHex);
    final radius = BorderRadius.circular(widget.size * 0.27);
    final bytes = _fetchedBytes;

    if (bytes != null) {
      return Container(
        width: widget.size,
        height: widget.size,
        padding: EdgeInsets.all(widget.size * 0.14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(color: const Color(0x18000000)),
          boxShadow: [
            BoxShadow(
              color: bg.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.size * 0.15),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              iconForName(widget.iconName),
              color: bg,
              size: widget.iconSize ?? widget.size * 0.52,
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
            color: bg.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        iconForName(widget.iconName),
        color: Colors.white,
        size: widget.iconSize ?? widget.size * 0.52,
      ),
    );
  }
}
