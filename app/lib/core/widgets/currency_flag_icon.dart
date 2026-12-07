import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/currency_converter.dart';

/// Crisp vector flag badge for each supported currency code.
/// Uses [CustomPainter] instead of Unicode flag emojis so Windows renders real flags
/// rather than two-letter country codes.
class CurrencyFlagIcon extends StatelessWidget {
  const CurrencyFlagIcon({
    super.key,
    required this.currency,
    this.width = 22,
    this.height = 16,
    this.borderRadius = 3.5,
  });

  final String currency;
  final double width;
  final double height;
  final double borderRadius;

  static const Set<String> supportedCurrencies = {
    'CNY',
    'USD',
    'HKD',
    'TWD',
    'JPY',
    'KRW',
    'EUR',
    'GBP',
    'TRY',
    'SGD',
    'AUD',
    'CAD',
    'CHF',
    'RUB',
    'INR',
    'THB',
    'MYR',
    'VND',
  };

  @override
  Widget build(BuildContext context) {
    final code = currency.trim().toUpperCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.black.withValues(alpha: 0.14);

    if (!supportedCurrencies.contains(code)) {
      return Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: borderColor, width: 0.7),
        ),
        child: Text(
          code.length > 3 ? code.substring(0, 3) : code,
          style: TextStyle(
            fontSize: (height * 0.5).clamp(7.0, 10.0),
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 0.7),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          math.max(0.0, borderRadius - 0.6),
        ),
        child: CustomPaint(
          size: Size(width, height),
          painter: _CurrencyFlagPainter(code),
        ),
      ),
    );
  }
}

/// Compact row showing the currency's flag icon followed by its localized label.
class CurrencyLabelRow extends StatelessWidget {
  const CurrencyLabelRow({
    super.key,
    required this.currency,
    required this.languageCode,
    this.flagWidth = 22,
    this.flagHeight = 16,
    this.textStyle,
  });

  final String currency;
  final String languageCode;
  final double flagWidth;
  final double flagHeight;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CurrencyFlagIcon(
          currency: currency,
          width: flagWidth,
          height: flagHeight,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            CurrencyConverter.labelFor(currency, languageCode),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: textStyle,
          ),
        ),
      ],
    );
  }
}

class _CurrencyFlagPainter extends CustomPainter {
  const _CurrencyFlagPainter(this.code);

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    switch (code) {
      case 'CNY':
        _paintCny(canvas, size);
      case 'USD':
        _paintUsd(canvas, size);
      case 'HKD':
        _paintHkd(canvas, size);
      case 'TWD':
        _paintTwd(canvas, size);
      case 'JPY':
        _paintJpy(canvas, size);
      case 'KRW':
        _paintKrw(canvas, size);
      case 'EUR':
        _paintEur(canvas, size);
      case 'GBP':
        _paintGbp(canvas, size);
      case 'TRY':
        _paintTry(canvas, size);
      case 'SGD':
        _paintSgd(canvas, size);
      case 'AUD':
        _paintAud(canvas, size);
      case 'CAD':
        _paintCad(canvas, size);
      case 'CHF':
        _paintChf(canvas, size);
      case 'RUB':
        _paintHorizontalBands(
          canvas,
          size,
          const [Colors.white, Color(0xFF0039A6), Color(0xFFD52B1E)],
        );
      case 'INR':
        _paintInr(canvas, size);
      case 'THB':
        _paintThb(canvas, size);
      case 'MYR':
        _paintMyr(canvas, size);
      case 'VND':
        _paintVnd(canvas, size);
    }
  }

  void _fillRect(Canvas canvas, Rect rect, Color color) {
    canvas.drawRect(rect, Paint()..color = color);
  }

  void _paintHorizontalBands(
    Canvas canvas,
    Size size,
    List<Color> colors,
  ) {
    final bandH = size.height / colors.length;
    for (var i = 0; i < colors.length; i++) {
      _fillRect(
        canvas,
        Rect.fromLTWH(0, i * bandH, size.width, bandH + 0.3),
        colors[i],
      );
    }
  }

  void _drawStar(
    Canvas canvas,
    Offset center,
    double outerR,
    Color color, {
    double rotationRad = -math.pi / 2,
    int points = 5,
  }) {
    final innerR = outerR * 0.382;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = rotationRad + i * math.pi / points;
      final x = center.dx + math.cos(angle) * r;
      final y = center.dy + math.sin(angle) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintCny(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFDE2910));
    const gold = Color(0xFFFFDE00);
    _drawStar(canvas, Offset(w * 0.17, h * 0.27), h * 0.15, gold);
    _drawStar(
      canvas,
      Offset(w * 0.33, h * 0.13),
      h * 0.055,
      gold,
      rotationRad: 0.3,
    );
    _drawStar(
      canvas,
      Offset(w * 0.39, h * 0.24),
      h * 0.055,
      gold,
      rotationRad: 0.7,
    );
    _drawStar(
      canvas,
      Offset(w * 0.39, h * 0.38),
      h * 0.055,
      gold,
      rotationRad: -0.2,
    );
    _drawStar(
      canvas,
      Offset(w * 0.33, h * 0.48),
      h * 0.055,
      gold,
      rotationRad: 0.4,
    );
  }

  void _paintUsd(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stripeH = h / 13.0;
    for (var i = 0; i < 13; i++) {
      _fillRect(
        canvas,
        Rect.fromLTWH(0, i * stripeH, w, stripeH + 0.25),
        i.isEven ? const Color(0xFFB22234) : Colors.white,
      );
    }
    final cantonW = w * 0.44;
    final cantonH = stripeH * 7.0;
    _fillRect(
      canvas,
      Rect.fromLTWH(0, 0, cantonW, cantonH),
      const Color(0xFF3C3B6E),
    );
    final dotPaint = Paint()..color = Colors.white;
    for (var row = 0; row < 4; row++) {
      final cols = row.isEven ? 4 : 3;
      for (var col = 0; col < cols; col++) {
        final dx = cantonW * ((row.isEven ? col + 0.65 : col + 1.15) / 4.3);
        final dy = cantonH * ((row + 0.75) / 4.5);
        canvas.drawCircle(Offset(dx, dy), h * 0.028, dotPaint);
      }
    }
  }

  void _paintHkd(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFDE2910));
    final center = Offset(w * 0.5, h * 0.5);
    final whitePaint = Paint()..color = Colors.white;
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * (2 * math.pi / 5);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -h * 0.16),
          width: h * 0.16,
          height: h * 0.27,
        ),
        whitePaint,
      );
      canvas.restore();
    }
    canvas.drawCircle(center, h * 0.05, Paint()..color = const Color(0xFFDE2910));
  }

  void _paintTwd(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFFE0000));
    _fillRect(
      canvas,
      Rect.fromLTWH(0, 0, w * 0.5, h * 0.5),
      const Color(0xFF000095),
    );
    final center = Offset(w * 0.25, h * 0.25);
    _drawStar(canvas, center, h * 0.17, Colors.white, points: 12);
    canvas.drawCircle(center, h * 0.105, Paint()..color = const Color(0xFF000095));
    canvas.drawCircle(center, h * 0.085, Paint()..color = Colors.white);
  }

  void _paintJpy(Canvas canvas, Size size) {
    _fillRect(canvas, Offset.zero & size, Colors.white);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.5),
      size.height * 0.3,
      Paint()..color = const Color(0xFFBC002D),
    );
  }

  void _paintKrw(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, Colors.white);
    final center = Offset(w * 0.5, h * 0.5);
    final r = h * 0.24;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFCD2E3A),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFF0047A0),
    );
    canvas.drawCircle(
      Offset(center.dx - r * 0.5, center.dy),
      r * 0.5,
      Paint()..color = const Color(0xFFCD2E3A),
    );
    canvas.drawCircle(
      Offset(center.dx + r * 0.5, center.dy),
      r * 0.5,
      Paint()..color = const Color(0xFF0047A0),
    );

    final barPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = math.max(1.0, h * 0.055)
      ..strokeCap = StrokeCap.butt;
    void drawCornerBars(double sx, double sy, double angle) {
      canvas.save();
      canvas.translate(w * sx, h * sy);
      canvas.rotate(angle);
      for (var i = -1; i <= 1; i++) {
        final y = i * h * 0.08;
        canvas.drawLine(Offset(-w * 0.07, y), Offset(w * 0.07, y), barPaint);
      }
      canvas.restore();
    }

    drawCornerBars(0.22, 0.24, -0.58);
    drawCornerBars(0.78, 0.24, 0.58);
    drawCornerBars(0.22, 0.76, 0.58);
    drawCornerBars(0.78, 0.76, -0.58);
  }

  void _paintEur(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFF003399));
    final center = Offset(w * 0.5, h * 0.5);
    final ringR = h * 0.33;
    const gold = Color(0xFFFFCC00);
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * (2 * math.pi / 12);
      final pos = Offset(
        center.dx + math.cos(a) * ringR,
        center.dy + math.sin(a) * ringR,
      );
      _drawStar(canvas, pos, h * 0.055, gold);
    }
  }

  void _paintGbp(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFF012169));
    final whiteDiag = Paint()
      ..color = Colors.white
      ..strokeWidth = h * 0.22;
    canvas.drawLine(Offset.zero, Offset(w, h), whiteDiag);
    canvas.drawLine(Offset(w, 0), Offset(0, h), whiteDiag);

    final redDiag = Paint()
      ..color = const Color(0xFFC8102E)
      ..strokeWidth = h * 0.095;
    canvas.drawLine(Offset.zero, Offset(w, h), redDiag);
    canvas.drawLine(Offset(w, 0), Offset(0, h), redDiag);

    _fillRect(
      canvas,
      Rect.fromLTWH(w * 0.5 - h * 0.16, 0, h * 0.32, h),
      Colors.white,
    );
    _fillRect(
      canvas,
      Rect.fromLTWH(0, h * 0.5 - h * 0.16, w, h * 0.32),
      Colors.white,
    );
    _fillRect(
      canvas,
      Rect.fromLTWH(w * 0.5 - h * 0.095, 0, h * 0.19, h),
      const Color(0xFFC8102E),
    );
    _fillRect(
      canvas,
      Rect.fromLTWH(0, h * 0.5 - h * 0.095, w, h * 0.19),
      const Color(0xFFC8102E),
    );
  }

  void _paintTry(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFE30A17));
    canvas.drawCircle(
      Offset(w * 0.38, h * 0.5),
      h * 0.25,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.435, h * 0.5),
      h * 0.2,
      Paint()..color = const Color(0xFFE30A17),
    );
    _drawStar(
      canvas,
      Offset(w * 0.62, h * 0.5),
      h * 0.125,
      Colors.white,
      rotationRad: -math.pi / 10,
    );
  }

  void _paintSgd(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _paintHorizontalBands(
      canvas,
      size,
      const [Color(0xFFEF3340), Colors.white],
    );
    canvas.drawCircle(
      Offset(w * 0.22, h * 0.25),
      h * 0.17,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.27, h * 0.25),
      h * 0.145,
      Paint()..color = const Color(0xFFEF3340),
    );
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * (2 * math.pi / 5);
      final pos = Offset(
        w * 0.3 + math.cos(a) * h * 0.11,
        h * 0.25 + math.sin(a) * h * 0.11,
      );
      _drawStar(canvas, pos, h * 0.036, Colors.white);
    }
  }

  void _paintAud(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFF00008B));
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w * 0.5, h * 0.5));
    _paintGbp(canvas, Size(w * 0.5, h * 0.5));
    canvas.restore();
    _drawStar(canvas, Offset(w * 0.25, h * 0.74), h * 0.11, Colors.white, points: 7);
    _drawStar(canvas, Offset(w * 0.75, h * 0.22), h * 0.06, Colors.white, points: 7);
    _drawStar(canvas, Offset(w * 0.65, h * 0.44), h * 0.06, Colors.white, points: 7);
    _drawStar(canvas, Offset(w * 0.85, h * 0.40), h * 0.06, Colors.white, points: 7);
    _drawStar(canvas, Offset(w * 0.75, h * 0.77), h * 0.065, Colors.white, points: 7);
  }

  void _paintCad(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const red = Color(0xFFFF0000);
    _fillRect(canvas, Offset.zero & size, Colors.white);
    _fillRect(canvas, Rect.fromLTWH(0, 0, w * 0.25, h), red);
    _fillRect(canvas, Rect.fromLTWH(w * 0.75, 0, w * 0.25, h), red);
    final cx = w * 0.5;
    final cy = h * 0.5;
    final leaf = Path()
      ..moveTo(cx, cy - h * 0.30)
      ..lineTo(cx + w * 0.04, cy - h * 0.14)
      ..lineTo(cx + w * 0.13, cy - h * 0.18)
      ..lineTo(cx + w * 0.08, cy - h * 0.03)
      ..lineTo(cx + w * 0.15, cy + h * 0.03)
      ..lineTo(cx + w * 0.02, cy + h * 0.12)
      ..lineTo(cx + w * 0.02, cy + h * 0.28)
      ..lineTo(cx - w * 0.02, cy + h * 0.28)
      ..lineTo(cx - w * 0.02, cy + h * 0.12)
      ..lineTo(cx - w * 0.15, cy + h * 0.03)
      ..lineTo(cx - w * 0.08, cy - h * 0.03)
      ..lineTo(cx - w * 0.13, cy - h * 0.18)
      ..lineTo(cx - w * 0.04, cy - h * 0.14)
      ..close();
    canvas.drawPath(leaf, Paint()..color = red);
  }

  void _paintChf(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFFF0000));
    final armLen = h * 0.60;
    final armThick = h * 0.20;
    _fillRect(
      canvas,
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.5), width: armLen, height: armThick),
      Colors.white,
    );
    _fillRect(
      canvas,
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.5), width: armThick, height: armLen),
      Colors.white,
    );
  }

  void _paintInr(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _paintHorizontalBands(
      canvas,
      size,
      const [Color(0xFFFF9933), Colors.white, Color(0xFF138808)],
    );
    final center = Offset(w * 0.5, h * 0.5);
    final r = h * 0.135;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFF000080)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, h * 0.035),
    );
    canvas.drawCircle(center, h * 0.035, Paint()..color = const Color(0xFF000080));
  }

  void _paintThb(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = h / 6.0;
    _fillRect(canvas, Rect.fromLTWH(0, 0, w, unit + 0.2), const Color(0xFFA51931));
    _fillRect(canvas, Rect.fromLTWH(0, unit, w, unit + 0.2), Colors.white);
    _fillRect(canvas, Rect.fromLTWH(0, unit * 2, w, unit * 2 + 0.2), const Color(0xFF2D2A4A));
    _fillRect(canvas, Rect.fromLTWH(0, unit * 4, w, unit + 0.2), Colors.white);
    _fillRect(canvas, Rect.fromLTWH(0, unit * 5, w, unit + 0.2), const Color(0xFFA51931));
  }

  void _paintMyr(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stripeH = h / 14.0;
    for (var i = 0; i < 14; i++) {
      _fillRect(
        canvas,
        Rect.fromLTWH(0, i * stripeH, w, stripeH + 0.25),
        i.isEven ? const Color(0xFFCC0001) : Colors.white,
      );
    }
    final cantonW = w * 0.5;
    final cantonH = stripeH * 8.0;
    _fillRect(
      canvas,
      Rect.fromLTWH(0, 0, cantonW, cantonH),
      const Color(0xFF010066),
    );
    const yellow = Color(0xFFFFCC00);
    canvas.drawCircle(
      Offset(cantonW * 0.38, cantonH * 0.5),
      cantonH * 0.34,
      Paint()..color = yellow,
    );
    canvas.drawCircle(
      Offset(cantonW * 0.46, cantonH * 0.5),
      cantonH * 0.28,
      Paint()..color = const Color(0xFF010066),
    );
    _drawStar(
      canvas,
      Offset(cantonW * 0.66, cantonH * 0.5),
      cantonH * 0.22,
      yellow,
      points: 7,
    );
  }

  void _paintVnd(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillRect(canvas, Offset.zero & size, const Color(0xFFDA251D));
    _drawStar(canvas, Offset(w * 0.5, h * 0.5), h * 0.28, const Color(0xFFFFFF00));
  }

  @override
  bool shouldRepaint(covariant _CurrencyFlagPainter oldDelegate) =>
      oldDelegate.code != code;
}
