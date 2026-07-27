import 'package:flutter/material.dart';

/// Splash medalining rasmiy rang palitrasi (namuna logotipga mos).
///
/// Bu ranglar faqat splash sahnasiga tegishli — ilovaning asosiy mavzusi
/// `core/theme.dart` da (to'q ko'k + oq) va o'zgarmaydi.
class SplashPalette {
  SplashPalette._();

  // ── Oltin ──────────────────────────────────────────────────────────
  static const Color gold = Color(0xFFC9A227); // asosiy
  static const Color goldLight = Color(0xFFE8C766); // yorqin (yaltirash)
  static const Color goldDark = Color(0xFF9C7B1E); // to'q (soya)

  // ── Jigarrang ramka ────────────────────────────────────────────────
  static const Color frame = Color(0xFF8B5E2B);
  static const Color frameDark = Color(0xFF5E3D18);

  // ── Krem fon ───────────────────────────────────────────────────────
  static const Color cream = Color(0xFFFBF6E9);
  static const Color creamEdge = Color(0xFFEADFC4); // fon chekkasi (to'qroq)

  // ── O'zbekiston bayrog'i ───────────────────────────────────────────
  static const Color flagBlue = Color(0xFF0099B5);
  static const Color flagGreen = Color(0xFF1EB53A);
  static const Color flagRed = Color(0xFFCE1126);
  static const Color flagWhite = Color(0xFFFFFFFF);

  /// Oltin harflar/halqalar uchun tik gradient (yuqori yorqin → past to'q).
  static Shader goldShader(Rect rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [goldLight, gold, goldDark],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
}
