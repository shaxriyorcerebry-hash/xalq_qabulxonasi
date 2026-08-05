import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../splash_palette.dart';

// ── Umumiy yordamchilar ─────────────────────────────────────────────

/// Harfma-harf kirish uchun bosqichli (staggered) progress.
/// Global [g] dan `i`-harfning o'z progressini hisoblaydi va yumshoq
/// egri chiziq (easeOutCubic) bilan qaytaradi.
double _stagger(double g, int i, int n, {double delayStep = 0.06}) {
  final span = 1 - (n - 1) * delayStep;
  final p = ((g - i * delayStep) / span).clamp(0.0, 1.0);
  return Curves.easeOutCubic.transform(p);
}

/// Oltin gradient — alfa gradient ranglariga oldindan singdiriladi, shunda
/// har harfga alohida `saveLayer` qilish shart bo'lmaydi (arzon chizish).
Shader _goldShader(Rect rect, double alpha) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        SplashPalette.goldLight.withValues(alpha: alpha),
        SplashPalette.gold.withValues(alpha: alpha),
        SplashPalette.goldDark.withValues(alpha: alpha),
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(rect);

/// Harf o'lchovlari keshi — o'lchash **faqat** (harf, shrift) ga bog'liq,
/// [progress] ga emas. Kesh bo'lmasa har kadrda «QABULXONASI» uchun 11 ta
/// `TextPainter.layout()` bekorga qayta ishlardi (splash pasti — jank manbai).
/// Splash animatsiyasi davomida shrift o'lchami o'zgarmaydi, shu sabab kesh
/// bir marta to'ladi. (Statik — CustomPainter har kadrda qayta yaratiladi.)
final Map<String, Size> _glyphSizeCache = {};

/// Bitta harfning o'lchamini (keshdan) qaytaradi — o'lchash uchun.
Size _measure(String ch, double fontSize, double letterSpacing) {
  final key = '$ch|${fontSize.toStringAsFixed(2)}|$letterSpacing';
  final cached = _glyphSizeCache[key];
  if (cached != null) return cached;
  final tp = TextPainter(
    text: TextSpan(
      text: ch,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: letterSpacing,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final size = Size(tp.width, tp.height);
  _glyphSizeCache[key] = size;
  return size;
}

/// Harfni `origin` ga (chap-yuqori burchak) oltin gradient + jigarrang kontur
/// bilan chizadi. Kontur avval, to'ldirish keyin — harflar aniq ajralib turadi.
void _drawGlyph(
  Canvas canvas,
  String ch,
  Offset origin,
  Size glyph,
  double fontSize,
  double letterSpacing,
  double alpha,
) {
  final rect = Rect.fromLTWH(origin.dx, origin.dy, glyph.width, glyph.height);

  // Kontur (to'q jigarrang) — salobat va o'qilishlik uchun.
  TextPainter(
    text: TextSpan(
      text: ch,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: letterSpacing,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = fontSize * 0.085
          ..strokeJoin = StrokeJoin.round
          ..color = SplashPalette.frameDark.withValues(alpha: alpha * 0.9),
      ),
    ),
    textDirection: TextDirection.ltr,
  )
    ..layout()
    ..paint(canvas, origin);

  // Oltin to'ldirish.
  TextPainter(
    text: TextSpan(
      text: ch,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: letterSpacing,
        foreground: Paint()..shader = _goldShader(rect, alpha),
      ),
    ),
    textDirection: TextDirection.ltr,
  )
    ..layout()
    ..paint(canvas, origin);
}

// ── Yoy bo'ylab matn ────────────────────────────────────────────────

/// Doira yoyi bo'ylab egilgan matn ("QABULXONASI" — medal pastida).
///
/// Har harf `save → translate → rotate → drawText → restore` bilan o'z
/// burchagiga qo'yiladi va harfning "tepasi" markazga qaragan bo'ladi —
/// shunda matn pastda ham to'g'ri o'qiladi.
///
/// [progress] 0 → 1: harflar pastdan (markazdan tashqariga) yuqoriga
/// suzib chiqadi, harfma-harf kechikish bilan.
class ArcTextPainter extends CustomPainter {
  final String text;
  final double progress;

  /// Harf markazlari joylashadigan radius (medal radiusiga nisbatan).
  final double radiusFactor;

  /// Shrift o'lchami (medal diametriga nisbatan).
  final double fontFactor;

  const ArcTextPainter({
    required this.text,
    required this.progress,
    this.radiusFactor = 0.66,
    this.fontFactor = 0.078,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || text.isEmpty) return;

    final c = size.center(Offset.zero);
    final d = size.shortestSide;
    final r = d / 2 * 0.94 * radiusFactor;
    final fontSize = d * fontFactor;
    final chars = text.split('');

    // Harflarni o'lchab, umumiy yoy burchagini topamiz.
    final glyphs = chars.map((ch) => _measure(ch, fontSize, 0)).toList();
    final totalAngle =
        glyphs.fold<double>(0, (sum, g) => sum + g.width / r);

    // Pastda (θ = π/2) markazlashadi; chapdagi harf kattaroq burchakda.
    var cursor = math.pi / 2 + totalAngle / 2;

    for (var i = 0; i < chars.length; i++) {
      final g = glyphs[i];
      final step = g.width / r;
      final theta = cursor - step / 2;
      cursor -= step;

      final p = _stagger(progress, i, chars.length);
      if (p <= 0) continue;

      // Kirishda harf markazdan tashqariga (pastga) suriladi, so'ng joyiga keladi.
      final outward = (1 - p) * fontSize * 0.5;

      canvas.save();
      canvas.translate(c.dx, c.dy);
      // φ = θ − π/2 → harfning "tepasi" markazga qaraydi (matn to'g'ri o'qiladi).
      canvas.rotate(theta - math.pi / 2);
      canvas.translate(0, r);
      _drawGlyph(
        canvas,
        chars[i],
        Offset(-g.width / 2, -g.height / 2 + outward),
        Size(g.width, g.height),
        fontSize,
        0,
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ArcTextPainter old) =>
      old.progress != progress || old.text != text;
}

// ── To'g'ri (gorizontal) sarlavha ───────────────────────────────────

/// Medal yuqorisidagi to'g'ri sarlavha ("XALQ") — katta, salobatli oltin
/// harflar. [progress] 0 → 1: harflar yuqoridan pastga tushib joylashadi.
class BannerTextPainter extends CustomPainter {
  final String text;
  final double progress;

  /// Matn markazining vertikal joyi (0 = yuqori, 1 = past).
  final double centerYFactor;

  /// Shrift o'lchami (medal diametriga nisbatan).
  final double fontFactor;

  /// Harflar orasidagi qo'shimcha bo'shliq (shrift o'lchamiga nisbatan).
  final double spacingFactor;

  const BannerTextPainter({
    required this.text,
    required this.progress,
    this.centerYFactor = 0.205,
    this.fontFactor = 0.13,
    this.spacingFactor = 0.06,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || text.isEmpty) return;

    final d = size.shortestSide;
    final fontSize = d * fontFactor;
    final spacing = fontSize * spacingFactor;
    final chars = text.split('');

    final glyphs = chars.map((ch) => _measure(ch, fontSize, 0)).toList();
    final totalWidth = glyphs.fold<double>(0, (sum, g) => sum + g.width) +
        spacing * (chars.length - 1);

    var x = size.width / 2 - totalWidth / 2;
    final centerY = size.height * centerYFactor;

    for (var i = 0; i < chars.length; i++) {
      final g = glyphs[i];
      final p = _stagger(progress, i, chars.length, delayStep: 0.08);
      if (p > 0) {
        // Yuqoridan pastga tushish.
        final dy = -(1 - p) * fontSize * 0.55;
        _drawGlyph(
          canvas,
          chars[i],
          Offset(x, centerY - g.height / 2 + dy),
          Size(g.width, g.height),
          fontSize,
          0,
          p,
        );
      }
      x += g.width + spacing;
    }
  }

  @override
  bool shouldRepaint(BannerTextPainter old) =>
      old.progress != progress || old.text != text;
}
