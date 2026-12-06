import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
    case 'folder':
      return CupertinoIcons.folder;
    default:
      return CupertinoIcons.creditcard_fill;
  }
}

class BrandSquircle extends StatelessWidget {
  const BrandSquircle({
    super.key,
    required this.iconName,
    required this.brandColorHex,
    this.size = 44,
    this.iconSize,
  });

  final String iconName;
  final String brandColorHex;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.parseHexColor(brandColorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.27),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        iconForName(iconName),
        color: Colors.white,
        size: iconSize ?? size * 0.52,
      ),
    );
  }
}
