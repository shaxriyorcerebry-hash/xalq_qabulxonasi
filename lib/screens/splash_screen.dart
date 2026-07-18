import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../data/app_data.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Kreativ animatsion splash — ilovaga kirishdan oldin ishlaydi.
///
/// Sahna: nur dog'lari fonida logo elastik paydo bo'ladi, atrofida aylanuvchi
/// "kometa" halqa va tarqaluvchi to'lqinlar; sarlavha shimmer bilan, tashkilot
/// nomi so'zma-so'z chiqadi.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  /// Asosiy vaqt chizig'i (bir marta).
  late final AnimationController _main =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  /// Uzluksiz effektlar.
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  late final AnimationController _ripple =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
  late final AnimationController _shimmer =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..repeat();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  late final Animation<double> _logoFade =
      CurvedAnimation(parent: _main, curve: const Interval(0.02, 0.28, curve: Curves.easeOut));
  late final Animation<double> _logoScale =
      CurvedAnimation(parent: _main, curve: const Interval(0.02, 0.52, curve: Curves.elasticOut));
  late final Animation<double> _ringIn =
      CurvedAnimation(parent: _main, curve: const Interval(0.12, 0.40, curve: Curves.easeIn));
  late final Animation<double> _lineIn =
      CurvedAnimation(parent: _main, curve: const Interval(0.44, 0.60, curve: Curves.easeOutCubic));
  late final Animation<double> _dotsIn =
      CurvedAnimation(parent: _main, curve: const Interval(0.78, 1.0, curve: Curves.easeOut));

  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _main.forward();
    _main.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 450), () {
          if (mounted) widget.onDone();
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Logoni oldindan dekodlash — keyingi ekranlarda "miltillash" bo'lmasin.
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(AppConfig.logoAsset), context);
    }
  }

  @override
  void dispose() {
    _main.dispose();
    _spin.dispose();
    _ripple.dispose();
    _shimmer.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final words = t.orgFullNameRegional.split(' ');

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.navyDeep, Color(0xFF071A33)],
          ),
        ),
        child: Stack(
          children: [
            // ── Dekorativ nur dog'lari ──
            Positioned(
              top: -70,
              left: -60,
              child: _GlowBlob(size: 240, color: Colors.white.withValues(alpha: 0.05), pulse: _pulse),
            ),
            Positioned(
              bottom: -90,
              right: -70,
              child: _GlowBlob(size: 300, color: AppColors.sky.withValues(alpha: 0.12), pulse: _pulse),
            ),
            SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    // ── Logo sahnasi ──
                    RepaintBoundary(
                      child: SizedBox(
                        width: 200,
                        height: 200,
                        child: Stack(
                          fit: StackFit.expand,
                          alignment: Alignment.center,
                          children: [
                            // tarqaluvchi to'lqinlar (2 ta, yarim fazada)
                            AnimatedBuilder(
                              animation: Listenable.merge([_ripple, _logoFade]),
                              builder: (context, _) {
                                Widget ring(double phase) {
                                  final v = (_ripple.value + phase) % 1.0;
                                  return Opacity(
                                    opacity: (1 - v) * 0.30 * _logoFade.value,
                                    child: Transform.scale(
                                      scale: 0.68 + v * 0.85,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 1.4),
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                return Stack(fit: StackFit.expand, children: [ring(0), ring(0.5)]);
                              },
                            ),
                            // aylanuvchi "kometa" halqa
                            AnimatedBuilder(
                              animation: Listenable.merge([_spin, _ringIn]),
                              builder: (context, _) {
                                return Opacity(
                                  opacity: _ringIn.value,
                                  child: Transform.rotate(
                                    angle: _spin.value * 2 * math.pi,
                                    child: const CustomPaint(painter: _CometArcPainter(Colors.white)),
                                  ),
                                );
                              },
                            ),
                            // logo orqasidagi nafas oluvchi nur
                            Center(
                              child: AnimatedBuilder(
                                animation: _pulse,
                                builder: (context, _) => Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.sky.withValues(alpha: 0.28 + 0.22 * _pulse.value),
                                        blurRadius: 60,
                                        spreadRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // logo — elastik kirish
                            Center(
                              child: FadeTransition(
                                opacity: _logoFade,
                                child: ScaleTransition(
                                  scale: _logoScale,
                                  child: const BrandLogo(size: 112),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // ── Sarlavha (shimmer) ──
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 950),
                      duration: const Duration(milliseconds: 500),
                      begin: const Offset(0, 18),
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _shimmer,
                          builder: (context, child) {
                            final x = -1.6 + 3.2 * _shimmer.value;
                            return ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (rect) => LinearGradient(
                                begin: Alignment(x - 0.6, 0),
                                end: Alignment(x + 0.6, 0),
                                colors: const [Colors.white, Color(0xFFA8CBFF), Colors.white],
                              ).createShader(rect),
                              child: child,
                            );
                          },
                          child: const Text(
                            'Xalq qabulxonasi',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ── O'suvchi chiziq ──
                    AnimatedBuilder(
                      animation: _lineIn,
                      builder: (context, _) => Transform.scale(
                        scaleX: _lineIn.value,
                        child: Container(
                          width: 52,
                          height: 3,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // ── Tashkilot nomi — so'zma-so'z ──
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 34),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          for (int i = 0; i < words.length; i++)
                            FadeSlideIn(
                              delay: Duration(milliseconds: 1350 + i * 85),
                              duration: const Duration(milliseconds: 380),
                              begin: const Offset(0, 12),
                              child: Text(
                                words[i],
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 13.5,
                                  height: 1.45,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 4),
                    // ── Yuklovchi nuqtalar ──
                    FadeTransition(opacity: _dotsIn, child: const _LoadingDots()),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aylanuvchi "kometa" yoy — dumi shaffoflashib boradi.
class _CometArcPainter extends CustomPainter {
  final Color color;
  const _CometArcPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.9)],
        stops: const [0.45, 1.0],
      ).createShader(rect);
    canvas.drawArc(rect, 0.08, 2 * math.pi * 0.82, false, paint);
  }

  @override
  bool shouldRepaint(covariant _CometArcPainter oldDelegate) => oldDelegate.color != color;
}

/// Fonda yumshoq nur dog'i (radial gradient, pulslanadi).
class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;
  final Animation<double> pulse;
  const _GlowBlob({required this.size, required this.color, required this.pulse});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: FadeTransition(
        opacity: Tween(begin: 0.6, end: 1.0).animate(pulse),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      ),
    );
  }
}

/// Uchta pulslanuvchi nuqta.
class _LoadingDots extends StatefulWidget {
  const _LoadingDots();
  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = ((_c.value + i * 0.2) % 1.0);
              final scale = 0.6 + 0.4 * (1 - (2 * v - 1).abs());
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
