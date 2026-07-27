import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../splash_palette.dart';

/// Medalning tangasimon ramkasi: konsentrik halqalar + ichki krem disk.
///
/// [progress] — halqaning aylana bo'ylab "zarb qilinib chizilishi" (0 → 1);
/// 0 da hech narsa, 1 da halqa to'liq yopiladi. Yuqoridan (−90°) boshlanadi.
///
/// Metall ko'rinish sobit `SweepGradient` bilan beriladi — aylanuvchi/
/// miltillovchi effekt yo'q (rasmiy, vazmin ko'rinish).
class CoinRingPainter extends CustomPainter {
  final double progress;

  const CoinRingPainter({required this.progress});

  /// Metall yorug'lik burchagi (sobit).
  static const double _metalAngle = -0.6;

  /// Halqa yuqori nuqtadan boshlab chiziladi.
  static const double _start = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final c = size.center(Offset.zero);
    // 6% chekka bo'sh joy — soya va nur halqa tashqarisiga chiqsa kesilmasin.
    final r = size.shortestSide / 2 * 0.94;
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);

    // ── 1. Medal ostidagi soya (chuqurlik) ───────────────────────────
    canvas.drawCircle(
      c + Offset(0, r * 0.035),
      r * 0.95,
      Paint()
        ..color = SplashPalette.frameDark.withValues(alpha: 0.18 * progress)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.09),
    );

    // ── 2. Ichki krem disk (medal yuzi) ──────────────────────────────
    // Halqa chizilishining birinchi yarmida yumshoq paydo bo'ladi.
    final faceIn = (progress / 0.5).clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      r * 0.905,
      Paint()..color = SplashPalette.cream.withValues(alpha: faceIn),
    );

    // ── 3. Oltin halqa (metall yaltirash — aylanuvchi SweepGradient) ─
    final goldRect = Rect.fromCircle(center: c, radius: r * 0.875);
    canvas.drawArc(
      goldRect,
      _start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.075
        ..shader = SweepGradient(
          colors: const [
            SplashPalette.goldDark,
            SplashPalette.goldLight,
            SplashPalette.gold,
            SplashPalette.goldLight,
            SplashPalette.goldDark,
            SplashPalette.gold,
            SplashPalette.goldLight,
            SplashPalette.goldDark,
          ],
          stops: const [0.0, 0.14, 0.28, 0.42, 0.57, 0.71, 0.86, 1.0],
          transform: const GradientRotation(_metalAngle),
        ).createShader(goldRect),
    );

    // ── 4. Tashqi jigarrang qalin ramka ──────────────────────────────
    final frameRect = Rect.fromCircle(center: c, radius: r * 0.955);
    canvas.drawArc(
      frameRect,
      _start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.085
        ..shader = SweepGradient(
          colors: const [
            SplashPalette.frameDark,
            SplashPalette.frame,
            SplashPalette.frameDark,
            SplashPalette.frame,
            SplashPalette.frameDark,
          ],
          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
          transform: const GradientRotation(_metalAngle),
        ).createShader(frameRect),
    );

    // ── 5. Ichki ingichka oltin chiziqlar (hoshiya) ──────────────────
    for (final spec in const [(0.800, 0.011), (0.780, 0.005)]) {
      final ringRect = Rect.fromCircle(center: c, radius: r * spec.$1);
      canvas.drawArc(
        ringRect,
        _start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * spec.$2
          ..shader = SplashPalette.goldShader(ringRect),
      );
    }
  }

  @override
  bool shouldRepaint(CoinRingPainter old) => old.progress != progress;
}
