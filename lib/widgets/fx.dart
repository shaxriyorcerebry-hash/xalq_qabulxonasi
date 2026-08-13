import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 3D / gradient effektlar to'plami — tashqi kutubxonasiz, faqat Flutter
/// `Matrix4` perspektiv transformlari. Barcha animatsiyalar yengil
/// (bir martalik kirish yoki sekin sikl) — 60fps saqlanadi.

// ── 3D perspektiv kirish ─────────────────────────────────────────────
/// Element sahnaga chuqurlikdan "ko'tarilib" kiradi: perspektiv rotateX
/// + siljish + xiralikdan ochilish. Ro'yxat elementlari uchun stagger
/// bilan ishlatiladi.
class Enter3D extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Boshlang'ich egilish burchagi (radian). Musbat — pastdan ag'darilib chiqadi.
  final double angle;
  final double dy;

  const Enter3D({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.angle = 0.18,
    this.dy = 26,
  });

  @override
  State<Enter3D> createState() => _Enter3DState();
}

class _Enter3DState extends State<Enter3D> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  late final CurvedAnimation _t =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    // Egri chiziq ota-kontrollerdan **oldin** tashlanadi — u o'z listener'ini
    // aynan shunda yechadi (allaqachon `dispose` qilingan kontroller bilan
    // ishlash `assert` ga uriladi).
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final v = _t.value;
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0016) // perspektiv chuqurligi
          ..translateByDouble(0.0, (1 - v) * widget.dy, 0.0, 1.0)
          ..rotateX((1 - v) * widget.angle);
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform(transform: m, alignment: Alignment.topCenter, child: child),
        );
      },
      child: widget.child,
    );
  }
}

// ── Interaktiv 3D egilish (tilt) ─────────────────────────────────────
/// Bosilganda karta barmoq tomonga 3D egiladi va biroz kichrayadi —
/// "shisha karta" effekti. Qo'yib yuborilganda yumshoq qaytadi.
class Tilt3D extends StatefulWidget {
  final Widget child;

  /// Maksimal egilish (radian). 0.05 ≈ 3°.
  final double maxTilt;
  final double pressedScale;

  const Tilt3D({super.key, required this.child, this.maxTilt = 0.045, this.pressedScale = 0.985});

  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> with SingleTickerProviderStateMixin {
  /// Bitta kontroller ikkala qiymatni (egilish + kichrayish) boshqaradi —
  /// ilgari ikkita ichma-ich `TweenAnimationBuilder` va `LayoutBuilder` bor
  /// edi; uzun ro'yxatlarda (har karta uchun bittadan) bu sezilarli
  /// layout xarajati berardi.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
  );

  Offset _tilt = Offset.zero; // x → rotateY, y → rotateX

  /// O'lchamni `LayoutBuilder`siz olamiz — bosilgan paytda `context.size`
  /// allaqachon ma'lum, shuning uchun qo'shimcha layout bosqichi kerak emas.
  Size get _size => context.size ?? const Size(200, 100);

  void _update(Offset local) {
    final size = _size;
    if (size.width == 0 || size.height == 0) return;
    // Markazdan chetlanish −1..1 oraliqda
    final dx = (local.dx / size.width) * 2 - 1;
    final dy = (local.dy / size.height) * 2 - 1;
    _tilt = Offset(dx.clamp(-1, 1) * widget.maxTilt, -dy.clamp(-1, 1) * widget.maxTilt);
    _c.forward();
  }

  void _reset() => _c.reverse();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) => _update(e.localPosition),
      onPointerMove: (e) => _update(e.localPosition),
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: AnimatedBuilder(
        animation: _c,
        // `child` qayta qurilmaydi — faqat transform qatlami yangilanadi.
        child: widget.child,
        builder: (context, child) {
          final v = Curves.easeOut.transform(_c.value);
          final scale = 1 - (1 - widget.pressedScale) * v;
          final m = Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(_tilt.dx * v)
            ..rotateX(_tilt.dy * v)
            ..scaleByDouble(scale, scale, 1.0, 1.0);
          // ⚠️ `Transform` **doim** qaytariladi (tinch holatda ham — birlik
          // matritsa bilan). Ilgari `v == 0` da child to'g'ridan-to'g'ri
          // qaytarilardi: widget daraxti strukturasi o'zgarib, ichkaridagi
          // `InkWell` ning gesture recognizer'i qayta yaratilardi va
          // **birinchi bosish yo'qolardi** (kartaga ikki marta bosish kerak edi).
          return Transform(transform: m, alignment: Alignment.center, child: child);
        },
      ),
    );
  }
}

// ── Jonli gradient ──────────────────────────────────────────────────
/// Ikki rang to'plami orasida sekin "nafas oladigan" gradient fon.
/// Hero banner va login foni uchun.
class AnimatedGradientBox extends StatefulWidget {
  final List<Color> colorsA;
  final List<Color> colorsB;
  final Duration period;
  final BorderRadius? borderRadius;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const AnimatedGradientBox({
    super.key,
    required this.colorsA,
    required this.colorsB,
    required this.child,
    this.period = const Duration(seconds: 5),
    this.borderRadius,
    this.padding,
  });

  @override
  State<AnimatedGradientBox> createState() => _AnimatedGradientBoxState();
}

class _AnimatedGradientBoxState extends State<AnimatedGradientBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period)..repeat(reverse: true);
  late final CurvedAnimation _t =
      CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Alohida layer — gradient almashinuvi atrofni qayta chizdirmasin
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) {
          final v = _t.value;
          final colors = List<Color>.generate(
            widget.colorsA.length,
            (i) => Color.lerp(widget.colorsA[i], widget.colorsB[i % widget.colorsB.length], v)!,
          );
          // Yorug'lik burchagi ham sekin suriladi — "tirik" his beradi
          final begin = Alignment.lerp(Alignment.topLeft, Alignment.topRight, v * 0.6)!;
          final end = Alignment.lerp(Alignment.bottomRight, Alignment.bottomLeft, v * 0.6)!;
          return Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: begin, end: end, colors: colors),
              borderRadius: widget.borderRadius,
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

// ── Suzuvchi (float) element ────────────────────────────────────────
/// Element sekin yuqoriga-pastga suzadi — hero ikonkalar uchun.
class Floating extends StatefulWidget {
  final Widget child;
  final double amplitude;
  final Duration period;

  const Floating({super.key, required this.child, this.amplitude = 5, this.period = const Duration(seconds: 3)});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, math.sin(_c.value * 2 * math.pi) * widget.amplitude),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

// ── 3D aylanib kirish (flip-in) ─────────────────────────────────────
/// Muvaffaqiyat belgisi kabi aksent elementlar uchun: rotateY bilan
/// ag'darilib, elastik kattalashib kiradi.
class FlipIn3D extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  const FlipIn3D({super.key, required this.child, this.duration = const Duration(milliseconds: 800), this.delay = Duration.zero});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration + delay,
      curve: Interval(
        delay.inMilliseconds / (duration + delay).inMilliseconds,
        1,
        curve: Curves.elasticOut,
      ),
      builder: (context, v, child) {
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateY((1 - v) * math.pi / 2)
          ..scaleByDouble(0.6 + v * 0.4, 0.6 + v * 0.4, 1.0, 1.0);
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform(transform: m, alignment: Alignment.center, child: child),
        );
      },
      child: child,
    );
  }
}

// ── Rang yordamchilari ──────────────────────────────────────────────
/// Rangni yorqinlashtirish (HSL lightness bo'yicha).
Color lightenColor(Color c, [double amount = 0.14]) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

/// Rangni to'qlashtirish.
Color darkenColor(Color c, [double amount = 0.14]) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
}

// ── 3D ikonka bloki ─────────────────────────────────────────────────
/// Hajmli ("3D render" uslubidagi) ikonka: yumshoq **pastel** fon ustida
/// ko'p qatlamli ikonka — pastda to'q "asos" qatlami chuqurlik beradi,
/// ustida asosiy shakl, eng ustida yengil yorug'lik. Ostida yumshoq
/// tashlama soya.
///
/// Assetsiz ishlaydi (Material ikonkalari + qatlamlar), shuning uchun
/// istalgan rang va o'lchamda bir xil ko'rinadi.
///
/// ⚡ Ishlash: `blur` ishlatilmaydi — faqat `BoxShadow` va qatlamlar,
/// shuning uchun o'rta tabaqa qurilmalarda ham arzon.
class Icon3D extends StatelessWidget {
  final IconData icon;

  /// Asosiy rang — fon, qatlamlar va soya shundan hosil qilinadi.
  final Color color;

  /// Konteyner o'lchami (kvadrat).
  final double size;

  /// Sekin suzish (float) animatsiyasi kerakmi.
  final bool float;

  const Icon3D({
    super.key,
    required this.icon,
    required this.color,
    this.size = 52,
    this.float = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.30);
    // Ikonka konteynerning katta qismini egallaydi — uzoqdan ham aniq ko'rinadi.
    final glyph = size * 0.60;

    final box = SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          // Fon — **to'liq** aksent rangda (och emas): karta ichida yorqin
          // rangli blok bo'lib ajralib turadi.
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [lightenColor(color, 0.10), color, darkenColor(color, 0.10)],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.34),
              blurRadius: size * 0.26,
              offset: Offset(0, size * 0.12),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Yuqoridan tushayotgan yorug'lik — hajm hissi.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            // Ikonka ostidagi mikro-soya — shakl fondan "ko'tarilgandek".
            Transform.translate(
              offset: Offset(0, glyph * 0.045),
              child: Icon(icon, size: glyph, color: darkenColor(color, 0.26).withValues(alpha: 0.55)),
            ),
            Icon(icon, size: glyph, color: Colors.white),
          ],
        ),
      ),
    );

    if (!float) return box;
    return Floating(amplitude: 3, period: const Duration(seconds: 4), child: box);
  }
}

// ── Dekorativ shisha doira ──────────────────────────────────────────
/// Hero banner fonidagi yarim shaffof "shisha" doira — chuqurlik beradi.
class GlassCircle extends StatelessWidget {
  final double size;
  final double opacity;
  const GlassCircle({super.key, required this.size, this.opacity = 0.10});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: opacity * 1.6),
              Colors.white.withValues(alpha: opacity * 0.3),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: opacity)),
        ),
      ),
    );
  }
}

// ── 3D sahifa o'tishi ───────────────────────────────────────────────
/// Yangi sahifa chuqurlikdan perspektiv bilan ko'tarilib kiradi,
/// eski sahifa esa yumshoq orqaga "cho'kadi". Temaga ulanadi —
/// barcha `Navigator.push` lar avtomatik shu o'tishni oladi.
class Depth3DPageTransitionsBuilder extends PageTransitionsBuilder {
  const Depth3DPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // `CurvedAnimation` emas, `drive` — birinchisi route animatsiyasiga
    // listener qo'shadi va uni tashlab yuborish uchun `dispose()` joyi yo'q
    // (bu builder har `Navigator.push` da, hatto qayta qurilishlarda ham
    // chaqiriladi). `CurveTween` bilan natija bir xil, obuna esa qolmaydi.
    final enter = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    final exit = secondaryAnimation.drive(CurveTween(curve: Curves.easeInOut));

    return AnimatedBuilder(
      animation: Listenable.merge([enter, exit]),
      builder: (context, child) {
        final vIn = enter.value;
        final vOut = exit.value;

        // Kiruvchi sahifa: pastdan perspektiv bilan ko'tariladi
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0010)
          ..translateByDouble(0.0, (1 - vIn) * 36, 0.0, 1.0)
          ..rotateX((1 - vIn) * 0.05);

        // Ostda qolayotgan sahifa: biroz kichrayib xiralashadi
        final outScale = 1 - vOut * 0.045;

        return Opacity(
          opacity: vIn.clamp(0.0, 1.0),
          child: Transform(
            transform: m,
            alignment: Alignment.topCenter,
            child: Transform.scale(
              scale: outScale,
              child: Opacity(opacity: (1 - vOut * 0.35).clamp(0.0, 1.0), child: child),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
