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
  late final Animation<double> _t =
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

class _Tilt3DState extends State<Tilt3D> {
  Offset _tilt = Offset.zero; // x → rotateY, y → rotateX
  double _scale = 1;

  void _update(Offset local, Size size) {
    // Markazdan chetlanish −1..1 oraliqda
    final dx = (local.dx / size.width) * 2 - 1;
    final dy = (local.dy / size.height) * 2 - 1;
    setState(() {
      _tilt = Offset(dx.clamp(-1, 1) * widget.maxTilt, -dy.clamp(-1, 1) * widget.maxTilt);
      _scale = widget.pressedScale;
    });
  }

  void _reset() => setState(() {
        _tilt = Offset.zero;
        _scale = 1;
      });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxHeight == double.infinity ? 100 : box.maxHeight);
        return Listener(
          onPointerDown: (e) => _update(e.localPosition, size),
          onPointerMove: (e) => _update(e.localPosition, size),
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: _tilt),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            builder: (context, tilt, child) => TweenAnimationBuilder<double>(
              tween: Tween(end: _scale),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              builder: (context, scale, child) {
                final m = Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateY(tilt.dx)
                  ..rotateX(tilt.dy)
                  ..scaleByDouble(scale, scale, 1.0, 1.0);
                return Transform(transform: m, alignment: Alignment.center, child: child);
              },
              child: child,
            ),
            child: widget.child,
          ),
        );
      },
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
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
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
    final enter = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeInOut);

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
