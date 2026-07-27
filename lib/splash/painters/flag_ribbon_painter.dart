import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../splash_palette.dart';

/// Lenta qaysi tomonda joylashgani.
enum RibbonSide { left, right }

/// Medal yuzidagi bayroq lentasi — yoy shaklidagi konsentrik chiziqlar:
/// yashil · ingichka qizil · oq · ingichka qizil · ko'k (O'zbekiston bayrog'i).
///
/// [progress] 0 → 1 bo'lganda lenta o'z markazidan ikki tomonga **yozilib
/// ochiladi** (yoy uzunligi o'sadi).
class FlagRibbonPainter extends CustomPainter {
  final RibbonSide side;
  final double progress;

  const FlagRibbonPainter({required this.side, required this.progress});

  /// Lentaning to'liq yoy uzunligi (~60°, namuna logotipdagidek qisqa).
  /// Qisqa yoy tepada «XALQ», pastda «QABULXONASI» uchun joy qoldiradi —
  /// matnlar lenta ustiga chiqib ketmaydi.
  static const double _fullSweep = 1.05;

  /// Lenta markazi gorizontaldan biroz yuqorida (namuna logotipdagidek):
  /// chapda ~195°, o'ngda ~−15° (y pastga qaragan koordinatada).
  static const double _tilt = 0.26;

  /// Yoy qatlamlari: (radius ulushi, chiziq qalinligi ulushi, rang).
  static const List<(double, double, Color)> _bands = [
    (0.755, 0.030, SplashPalette.flagGreen),
    (0.735, 0.007, SplashPalette.flagRed),
    (0.722, 0.018, SplashPalette.flagWhite),
    (0.709, 0.007, SplashPalette.flagRed),
    (0.690, 0.030, SplashPalette.flagBlue),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.94;

    // Chap lenta 180°+tilt, o'ng lenta 0°−tilt atrofida markazlashadi.
    final center = side == RibbonSide.left ? math.pi + _tilt : -_tilt;
    final sweep = _fullSweep * progress.clamp(0.0, 1.0);
    final start = center - sweep / 2;

    for (final (radiusF, widthF, color) in _bands) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * radiusF),
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.butt
          ..strokeWidth = r * widthF
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(FlagRibbonPainter old) =>
      old.progress != progress || old.side != side;
}
