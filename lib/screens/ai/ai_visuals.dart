import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme.dart';

/// Sahna soati — **hech qachon o'ralmaydi**.
///
/// Ilgari fon ham, yadro ham 12 soniyalik takrorlanuvchi `AnimationController`
/// ga bog'langan edi: qiymat 1 dan 0 ga qaytgan lahzada halqalar aylanishi
/// sakrab, animatsiya «qayta boshlangan video» bo'lib ko'rinardi. Bu yerda
/// vaqt monoton o'sadi — barcha `sin`/`cos` lar cheksiz uzluksiz.
///
/// Ikki qiymat beriladi:
/// * [t] — bir tekis oqim (fon: yulduzlar, aurora, skaner tasmasi);
/// * [spin] — [tempo] ga ko'paytirilib **to'plangan** faza (yadro halqalari,
///   zarrachalar, chekka to'lqini). Tempo o'zgarganda faza sakramaydi —
///   faqat sur'at o'zgaradi, shuning uchun holat almashuvi ham silliq.
///
/// Birlik: 1.0 ≈ 12 soniya.
class AiSceneClock extends ChangeNotifier {
  AiSceneClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  double _t = 0;
  double _spin = 0;

  /// Yadro tezligi ko'paytiruvchisi (ovoz holatiga qarab o'zgaradi).
  double tempo = 1;

  double get t => _t;
  double get spin => _spin;

  void start() {
    if (_ticker.isActive) return;
    // `Ticker.start()` elapsed'ni noldan boshlaydi — bazani ham tiklaymiz.
    _last = Duration.zero;
    _ticker.start();
  }

  void stop() => _ticker.stop();

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    // Uzoq pauzadan keyin (ilova fonda turgan) bitta kadrда katta sakrash
    // bo'lmasin — qadam cheklanadi.
    final step = (dt > 0.05 ? 0.05 : dt) / 12;
    _t += step;
    _spin += step * tempo;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// AI maslahatchi ekranining **alohida vizual tili**.
///
/// Ilovaning qolgan qismi — oq kartalar, yumshoq soyalar, rasmiy ohang.
/// Bu yerda esa fuqaro butunlay boshqa muhitga tushadi: chuqur "kamera",
/// perspektiv neon panjara, 3D aylanuvchi yadro va HUD elementlari.
///
/// ⚠️ Ranglar brend oilasidan **chiqmaydi** — hammasi `AppColors` ning
/// ko'k oilasi. Firuza (teal-neon) ohang olib tashlandi: u ilovaning qolgan
/// ekranlaridagi ko'k bilan tushmasdi.
class AiPalette {
  AiPalette._();

  /// Fon — eng chuqur qatlamdan ufqqa qadar.
  static const Color abyss = Color(0xFF03080F);
  static const Color deep = Color(0xFF071A33); // AppGradients.splash oxiri
  static const Color mid = AppColors.navyDeep; // 0xFF0A2A50

  /// Neon aksentlar — brend ko'kining yorqinlik pog'onalari.
  static const Color neon = AppColors.skyLight; // 0xFF7FB0EA — asosiy nur
  static const Color neonBlue = AppColors.sky; // 0xFF4C8DE0
  static const Color neonDeep = AppColors.blue; // 0xFF1E5FBF

  /// `skyLight` ning yorug'roq varianti — halqa/zarrachalarni asosiy nurdan
  /// ajratish uchun (yangi oila emas, o'sha ko'kning ochroq pog'onasi).
  static const Color neonSoft = Color(0xFFAFCEF5);

  /// Matn — sof oq emas, ozgina moviy (ekran nuri hissi).
  static const Color ink = Color(0xFFE7EFFB);
  static const Color inkDim = Color(0xFFA6BEDA);
}

/// Ovoz holati — vizual qatlam `gemini_live_service` dan mustaqil bo'lishi
/// uchun shu yerda **takrorlanmaydi**; painter'lar tempo/amplitudani shu
/// yordamchi orqali oladi.
class AiPulse {
  const AiPulse({required this.tempo, required this.amp, required this.glow, this.sonar = false});

  /// Sikl tezligi ko'paytiruvchisi.
  final double tempo;

  /// Yadro chekkasining "qaynash" amplitudasi.
  final double amp;

  /// Halo yorqinligi (0..1).
  final double glow;

  /// Yadrodan tarqaladigan sonar to'lqinlari (mikrofon ochiq).
  final bool sonar;
}

// ─────────────────────────────────────────────────────────────────────
// 1. Fon — "kamera"
// ─────────────────────────────────────────────────────────────────────

/// Ekranning to'liq fonini egallaydigan chuqur sahna: yulduzlar, aurora,
/// perspektiv neon panjara va ufq nuri. `boot` — bir martalik kirish
/// animatsiyasi (panjara ufqdan tomon "yoyiladi").
class AiChamberBackground extends StatelessWidget {
  const AiChamberBackground({super.key, required this.clock, required this.boot});

  final AiSceneClock clock;
  final Animation<double> boot;

  @override
  Widget build(BuildContext context) {
    // ⚡ Ikki qatlam:
    //  1) **statik** sahna (asos gradienti, aurora, ufq nuri, vinyetka) —
    //     `RepaintBoundary` ichida bir marta rasterlanadi va keyin faqat
    //     kompozit qilinadi;
    //  2) **jonli** qatlam — faqat yulduzlar va skaner tasmasi.
    //
    // Ilgari hammasi bitta painter'da edi: har kadrda to'rtta to'liq
    // ekranli gradient qayta hisoblanardi (raster vaqti ~16 ms).
    return Stack(
      fit: StackFit.expand,
      children: [
        // `const` — instansiya kanonlashtiriladi, ya'ni ekran qayta
        // qurilganda ham bu qatlam qayta chizilmaydi.
        const RepaintBoundary(
          child: CustomPaint(painter: _StaticScenePainter(), size: Size.infinite),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([clock, boot]),
            builder: (context, _) => CustomPaint(
              painter: _ChamberPainter(t: clock.t, boot: boot.value),
              size: Size.infinite,
              willChange: true,
            ),
          ),
        ),
      ],
    );
  }
}

/// Vaqtga bog'liq bo'lmagan qatlamlar: asos gradienti, aurora dog'lari,
/// ufq nuri va vinyetka. Bir marta chiziladi.
class _StaticScenePainter extends CustomPainter {
  const _StaticScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final horizon = h * 0.615;

    // Asos: kosmik gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AiPalette.abyss, AiPalette.deep, AiPalette.mid],
          stops: [0.0, 0.58, 1.0],
        ).createShader(rect),
    );

    // Aurora — ikkita katta nur dog'i. Ilgari sekin suzardi, lekin 12 s da
    // kenglikning ~10 % iga siljish ko'zga bilinmasdi; statik qilinganda esa
    // har kadrdagi ikkita ulkan radial shader yo'qoladi.
    _ChamberPainter.radialGlow(canvas, Offset(w * 0.26, h * 0.16), w * 0.62, AiPalette.neonDeep, 0.20);
    _ChamberPainter.radialGlow(canvas, Offset(w * 0.78, h * 0.34), w * 0.52, AiPalette.neon, 0.10);

    // Ufq nuri
    final glowRect = Rect.fromLTRB(0, horizon - h * 0.20, w, horizon + h * 0.14);
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AiPalette.neon.withValues(alpha: 0),
            AiPalette.neon.withValues(alpha: 0.13),
            AiPalette.neon.withValues(alpha: 0),
          ],
        ).createShader(glowRect),
    );

    // Vinyetka — diqqat markazda qoladi
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.22),
          radius: 1.05,
          colors: [
            AiPalette.abyss.withValues(alpha: 0),
            AiPalette.abyss.withValues(alpha: 0.86),
          ],
          stops: const [0.52, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_StaticScenePainter old) => false;
}

/// Yulduz — bir marta (deterministik) hosil qilinadi, har kadrda emas.
class _Star {
  const _Star(this.x, this.y, this.r, this.spd, this.tw, this.ph);
  final double x, y, r, spd, tw, ph;
}

final List<_Star> _stars = List.generate(64, (i) {
  double h(double seed) => ((math.sin(seed * 127.1 + i * 311.7) * 43758.5453).abs()) % 1.0;
  return _Star(h(1.3), h(2.7), 0.6 + h(3.1) * 1.5, 0.01 + h(4.9) * 0.05, 0.4 + h(5.5) * 2.2, h(6.7) * 6.28);
});

class _ChamberPainter extends CustomPainter {
  _ChamberPainter({required this.t, required this.boot});

  final double t;
  final double boot;

  static void radialGlow(Canvas c, Offset o, double r, Color col, double alpha) {
    if (alpha <= 0.004 || r <= 0) return;
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [col.withValues(alpha: alpha), col.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.615;
    final reveal = Curves.easeOutCubic.transform(boot.clamp(0.0, 1.0));

    // ⚠️ Asos gradienti, aurora, ufq nuri va vinyetka bu yerda
    // **chizilmaydi** — ular `_StaticScenePainter` da, keshlangan qatlamda.
    // Bu yerda faqat haqiqatan harakatlanadigan narsa qoladi.

    // ── 1. Yulduz changi (faqat ufq ustida, parallaks bilan pastga oqadi)
    final starPaint = Paint();
    for (final s in _stars) {
      final y = ((s.y + t * s.spd) % 1.0) * horizon;
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * (t * s.tw * 6 + s.ph)));
      starPaint.color = AiPalette.neonSoft.withValues(alpha: tw * 0.55 * reveal);
      canvas.drawCircle(Offset(s.x * w, y), s.r, starPaint);
    }

    // ── 2. Skaner tasmasi — sekin pastga suriladi (tirik interfeys hissi)
    // ⚠️ Tasma **ikkala** chetida ham shaffofga chiqadi — bir tomoni keskin
    // uzilsa, ekran bo'ylab ko'zga tashlanadigan chiziq qolardi.
    // Yo'l ekrandan **tashqarida** boshlanib tashqarida tugaydi — sikl
    // yangilanganda tasma ko'zga tashlanib "sakramaydi".
    final sy = ((t * 2) % 1.0) * h * 1.32 - h * 0.16;
    final band = Rect.fromLTRB(0, sy - h * 0.10, w, sy + h * 0.04);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AiPalette.neon.withValues(alpha: 0),
            AiPalette.neon.withValues(alpha: 0.055 * reveal),
            AiPalette.neon.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(band),
    );

    // Kirish paytidagi **tez** skaner — ekran yuqoridan pastga "yoziladi".
    if (boot < 1) {
      final by = boot * h * 1.15;
      final bRect = Rect.fromLTRB(0, by - h * 0.16, w, by + h * 0.01);
      canvas.drawRect(
        bRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AiPalette.neon.withValues(alpha: 0),
              AiPalette.neon.withValues(alpha: 0.34 * (1 - boot)),
            ],
          ).createShader(bRect),
      );
      canvas.drawLine(
        Offset(0, by),
        Offset(w, by),
        Paint()
          ..strokeWidth = 1.6
          ..color = AiPalette.ink.withValues(alpha: 0.55 * (1 - boot)),
      );
    }
  }

  @override
  bool shouldRepaint(_ChamberPainter old) => old.t != t || old.boot != boot;
}

// ─────────────────────────────────────────────────────────────────────
// 2. 3D neyron yadro
// ─────────────────────────────────────────────────────────────────────

/// Ekranning yuragi: perspektiv proyeksiyada aylanuvchi uchta neon halqa,
/// ular ichida "qaynab" turgan plazma shar va 3D orbitadagi zarrachalar.
/// Halqalarning **orqa yarmi shar ostida**, old yarmi ustida chiziladi —
/// shu sabab chuqurlik haqiqiy ko'rinadi.
class AiNeuralCore extends StatelessWidget {
  const AiNeuralCore({
    super.key,
    required this.clock,
    required this.boot,
    required this.pulse,
    required this.size,
    required this.glyph,
    required this.onTap,
  });

  final AiSceneClock clock;
  final Animation<double> boot;
  final AiPulse pulse;
  final double size;
  final IconData glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([clock, boot]),
          builder: (context, _) {
            final b = const Interval(0.15, 0.85, curve: Curves.easeOutCubic).transform(boot.value);
            return SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(size, size),
                    painter: _CorePainter(t: clock.t, spin: clock.spin, boot: b, pulse: pulse),
                    isComplex: true,
                    willChange: true,
                  ),
                  Opacity(
                    opacity: const Interval(0.55, 1.0).transform(boot.value),
                    child: _CoreGlyph(icon: glyph, size: size * 0.17),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Halqa nuqtalari — bir kadrda bir marta hisoblanadi, uch marta ishlatiladi
/// (nur, orqa yarim, old yarim).
class _Ring {
  _Ring(Offset c, double rad, double tilt, double spin) {
    // 44 segment — 60 dan ko'zga farqi bilinmaydi, chizish esa 27 % arzon.
    const n = 44;
    final f = rad * 3.2;
    final ct = math.cos(tilt), st = math.sin(tilt);
    final cs = math.cos(spin), ss = math.sin(spin);
    for (var i = 0; i <= n; i++) {
      final th = i / n * 2 * math.pi;
      final x0 = math.cos(th) * rad;
      final y0 = math.sin(th) * rad;
      // X o'qi bo'ylab qiyalik → keyin Y o'qi bo'ylab aylanish.
      final y1 = y0 * ct;
      final z1 = y0 * st;
      final x2 = x0 * cs + z1 * ss;
      final z2 = -x0 * ss + z1 * cs;
      final k = f / (f - z2);
      pts.add(c + Offset(x2 * k, y1 * k));
      zs.add(z2 / rad); // −1..1
    }
  }

  final List<Offset> pts = [];
  final List<double> zs = [];

  Path get path {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx, pts[i].dy);
    }
    return p;
  }
}

/// 3D orbitadagi zarracha (yakuniy holati — ekran koordinatasi + chuqurlik).
class _Mote {
  const _Mote(this.p, this.z, this.r, this.color);
  final Offset p;
  final double z;
  final double r;
  final Color color;
}

class _CorePainter extends CustomPainter {
  _CorePainter({required this.t, required this.spin, required this.boot, required this.pulse});

  /// Bir tekis vaqt — tempoga bog'liq bo'lmagan detallar (yorug'lik dog'i).
  final double t;

  /// To'plangan faza — aylanish va to'lqinlar shundan oladi (uzluksiz).
  final double spin;

  final double boot;
  final AiPulse pulse;

  /// Organik "qaynayotgan" chekka — shar tirik ko'rinishi uchun.
  Path _blob(Offset c, double r, double amp, double phase) {
    final tt = spin * 4;
    final path = Path();
    const n = 72;
    for (var i = 0; i <= n; i++) {
      final th = i / n * 2 * math.pi;
      final w1 = math.sin(3 * th + 2 * math.pi * tt + phase);
      final w2 = math.sin(5 * th - 4 * math.pi * tt + phase * 1.7);
      final w3 = math.sin(2 * th + 2 * math.pi * tt + phase * 2.3);
      final rr = r * (1 + amp * (0.55 * w1 + 0.28 * w2 + 0.35 * w3));
      final p = c + Offset(math.cos(th), math.sin(th)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  /// Halqa nuri — **blursiz**: ikkita keng, past alfali chiziq.
  ///
  /// ⚡ Ilgari har halqa uchun `MaskFilter.blur` ishlatilardi — uchta halqa,
  /// ya'ni har kadrda uchta offscreen blur (GPU'da eng qimmat amal). Keng
  /// yarim shaffof chiziqlar ko'zga deyarli bir xil ko'rinadi, xarajati esa
  /// nolga yaqin.
  void _drawRing(Canvas canvas, _Ring ring, Color color, double alpha, double width) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      ring.path,
      p
        ..strokeWidth = width * 5.0
        ..color = color.withValues(alpha: alpha * 0.07),
    );
    canvas.drawPath(
      ring.path,
      p
        ..strokeWidth = width * 2.4
        ..color = color.withValues(alpha: alpha * 0.13),
    );
  }

  void _drawRingHalf(Canvas canvas, _Ring ring, Color color, double alpha, double width, bool front) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < ring.pts.length - 1; i++) {
      final z = (ring.zs[i] + ring.zs[i + 1]) / 2;
      if ((z >= 0) != front) continue;
      // Old tomon yorqin va yo'g'on, orqa tomon xira va ingichka — chuqurlik.
      final d = (z + 1) / 2; // 0 (orqa) .. 1 (old)
      paint
        ..strokeWidth = width * (0.45 + d * 0.9)
        ..color = color.withValues(alpha: alpha * (0.18 + d * 0.82));
      canvas.drawLine(ring.pts[i], ring.pts[i + 1], paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (boot <= 0.001) return;
    final c = size.center(Offset.zero);
    final rMax = size.shortestSide * 0.5;

    // Kirish: yadro elastik "yig'iladi", halqalar tez aylanib sekinlashadi.
    final grow = 0.35 + 0.65 * boot;
    final settle = (1 - boot) * 4.2;
    final r = rMax * 0.285 * grow;

    // ── 1. Halo — holatga qarab nafas oladi
    final breathe = 0.5 + 0.5 * math.sin(2 * math.pi * spin * 3);
    _ChamberPainter.radialGlow(
        canvas, c, rMax * 0.98, AiPalette.neon, (0.10 + 0.16 * pulse.glow) * (0.75 + 0.25 * breathe) * boot);
    _ChamberPainter.radialGlow(canvas, c, rMax * 0.55, AiPalette.neonBlue, 0.20 * pulse.glow * boot);

    // ── 2. Sonar to'lqinlari — "eshityapman" holatida
    if (pulse.sonar) {
      for (var i = 0; i < 3; i++) {
        final p = (spin * 6 + i / 3) % 1.0;
        canvas.drawCircle(
          c,
          r * (1.5 + p * 1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = AiPalette.neon.withValues(alpha: (1 - p) * 0.30 * boot),
        );
      }
    }

    // ── 3. Uchta halqa (3D) + 3D orbitadagi zarrachalar
    // `kSpin` — soat birligi 12 s bo'lgani uchun aylanish tezligi shu
    // ko'paytuvchi orqali sekundlarga keltiriladi (1 aylanish ≈ 2–5 s).
    // ⚠️ Faza `spin` dan olinadi (to'plangan) — soat o'ralmaydi, tempo
    // o'zgarganda ham halqa sakramaydi.
    const kSpin = 6.0;
    final rings = [
      (_Ring(c, rMax * 0.46 * grow, 1.18, 2 * math.pi * spin * 0.9 * kSpin + settle),
          AiPalette.neon, 0.95, 1.7),
      (_Ring(c, rMax * 0.40 * grow, -0.78, -2 * math.pi * spin * 0.7 * kSpin + 1.0 - settle),
          AiPalette.neonBlue, 0.80, 1.5),
      (_Ring(c, rMax * 0.49 * grow, 0.26, 2 * math.pi * spin * 0.45 * kSpin + 2.2 + settle * 0.6),
          AiPalette.neonSoft, 0.55, 1.2),
    ];

    final motes = <_Mote>[];
    const moteSpec = [
      (rf: 0.58, tilt: 0.9, spd: 1.0, ph: 0.0, sz: 2.6),
      (rf: 0.52, tilt: -0.5, spd: -1.4, ph: 1.3, sz: 2.0),
      (rf: 0.62, tilt: 0.2, spd: 0.7, ph: 2.6, sz: 1.7),
      (rf: 0.45, tilt: 1.3, spd: -0.9, ph: 3.9, sz: 2.3),
      (rf: 0.66, tilt: -1.0, spd: 1.2, ph: 5.2, sz: 1.5),
      (rf: 0.55, tilt: 0.6, spd: 1.6, ph: 0.7, sz: 1.9),
      (rf: 0.70, tilt: -0.2, spd: -0.6, ph: 2.0, sz: 1.4),
      (rf: 0.49, tilt: 1.05, spd: 1.1, ph: 4.6, sz: 2.1),
    ];
    for (final m in moteSpec) {
      final rad = rMax * m.rf * grow;
      final ang = 2 * math.pi * spin * m.spd * 4.0 + m.ph;
      final x0 = math.cos(ang) * rad;
      final y0 = math.sin(ang) * rad * math.cos(m.tilt);
      final z0 = math.sin(ang) * rad * math.sin(m.tilt);
      final f = rad * 3.2;
      final k = f / (f - z0);
      motes.add(_Mote(c + Offset(x0 * k, y0 * k), z0 / rad, m.sz, m.ph > 3 ? AiPalette.neonSoft : AiPalette.neon));
    }

    void paintMotes(bool front) {
      for (final m in motes) {
        if ((m.z >= 0) != front) continue;
        final d = (m.z + 1) / 2;
        final rr = m.r * (0.55 + d * 0.85) * grow;
        final a = (0.25 + d * 0.75) * boot;
        canvas.drawCircle(m.p, rr * 3.0, Paint()..color = m.color.withValues(alpha: a * 0.22));
        canvas.drawCircle(m.p, rr, Paint()..color = m.color.withValues(alpha: a));
      }
    }

    // Orqa qatlam: nur → orqa yarim halqalar → orqa zarrachalar
    for (final (ring, color, alpha, width) in rings) {
      _drawRing(canvas, ring, color, alpha * boot, width);
    }
    for (final (ring, color, alpha, width) in rings) {
      _drawRingHalf(canvas, ring, color, alpha * boot * 0.55, width, false);
    }
    paintMotes(false);

    // ── 4. Yadro — plazma shar
    final core = _blob(c, r, pulse.amp, 0);

    // Ostidagi yumshoq nur — blur o'rniga radial shader (ancha arzon,
    // ko'rinishi deyarli bir xil).
    _ChamberPainter.radialGlow(
      canvas,
      c,
      r * 1.85,
      AiPalette.neon,
      (0.26 + 0.22 * pulse.glow) * boot,
    );

    // Ichki energiya qatlamlari (chekkasi boshqa fazada qaynaydi)
    canvas.drawPath(
      _blob(c, r * 1.10, pulse.amp * 1.3, math.pi / 2),
      Paint()..color = AiPalette.neonDeep.withValues(alpha: 0.28 * boot),
    );

    // Asosiy shar — yuqori-chapdan tushayotgan yorug'lik bilan
    canvas.drawPath(
      core,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.36, -0.44),
          colors: [
            const Color(0xFFEAF2FF).withValues(alpha: 0.96),
            AiPalette.neon.withValues(alpha: 0.80),
            AiPalette.neonDeep.withValues(alpha: 0.88),
            const Color(0xFF04101F),
          ],
          stops: const [0.0, 0.30, 0.66, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.2)),
    );

    // Ichkarida suzuvchi "tomirlar"
    canvas.drawPath(
      _blob(c, r * 0.66, pulse.amp * 1.9, 2.4),
      Paint()
        ..color = const Color(0xFFBBD5FF).withValues(alpha: 0.16 * boot)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.14),
    );

    // Neon chekka (rim light)
    canvas.drawPath(
      core,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AiPalette.neon.withValues(alpha: 0.85 * boot),
    );

    // Shishasimon aks — "ho'l" hajm hissi
    final hi = c + Offset(-r * 0.34 + math.sin(2 * math.pi * t) * r * 0.05, -r * 0.40);
    canvas.drawCircle(
      hi,
      r * 0.30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22 * boot)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.16),
    );
    canvas.drawCircle(
      hi + Offset(r * 0.10, r * 0.05),
      r * 0.09,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42 * boot)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.04),
    );

    // Old qatlam: old yarim halqalar → old zarrachalar
    for (final (ring, color, alpha, width) in rings) {
      _drawRingHalf(canvas, ring, color, alpha * boot, width, true);
    }
    paintMotes(true);
  }

  @override
  bool shouldRepaint(_CorePainter old) =>
      old.t != t || old.spin != spin || old.boot != boot || old.pulse.amp != pulse.amp;
}

/// Yadro markazidagi belgi — oddiy ikonka emas: neon gradient + ko'p qatlamli
/// nur bilan "proyeksiya qilingan" ko'rinadi.
class _CoreGlyph extends StatelessWidget {
  const _CoreGlyph({required this.icon, required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, anim) => ScaleTransition(
        // `drive` — `CurvedAnimation` bu yerda tashlanmay qolardi (builder
        // ichida yaratiladi, `dispose()` chaqiradigan joy yo'q).
        scale: anim.drive(
          Tween<double>(begin: 0.55, end: 1).chain(CurveTween(curve: Curves.easeOutBack)),
        ),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: ShaderMask(
        key: ValueKey(icon),
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, AiPalette.neon],
        ).createShader(r),
        child: Icon(
          icon,
          size: size,
          color: Colors.white,
          shadows: const [
            Shadow(color: AiPalette.neon, blurRadius: 22),
            Shadow(color: Color(0xFF0B2A4A), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// 3. HUD elementlari
// ─────────────────────────────────────────────────────────────────────

/// Yarim shaffof "gologramma" panel — javob matni shu ichida turadi.
///
/// ⚠️ Ramka va burchak qavslari **olib tashlandi** — panel endi chegarasiz
/// yumshoq nur dog'i bo'lib, matn fonda "suzib" turgandek ko'rinadi.
class AiHoloPanel extends StatelessWidget {
  const AiHoloPanel({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(22, 20, 22, 20)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        // Chekkasi fonga to'liq singib ketadi — shu sabab keskin qirra yo'q.
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.95,
          colors: [
            AiPalette.neonDeep.withValues(alpha: 0.22),
            AiPalette.deep.withValues(alpha: 0.10),
            AiPalette.deep.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.62, 1.0],
        ),
      ),
      child: child,
    );
  }
}

/// Holat qatori — HUD uslubidagi bosh harfli, kengaytirilgan, nurli matn.
class AiStatusLine extends StatelessWidget {
  const AiStatusLine({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: Text(
        text.toUpperCase(),
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.2,
          color: color,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.75), blurRadius: 18),
          ],
        ),
      ),
    );
  }
}

/// Neon ekvalayzer — chiziqlar markazdan o'sadi va ostida aks etadi.
class AiEqualizer extends StatelessWidget {
  const AiEqualizer({super.key, required this.clock, this.bars = 22});

  final AiSceneClock clock;
  final int bars;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: clock,
        builder: (context, _) => CustomPaint(
          size: const Size(double.infinity, 34),
          painter: _EqualizerPainter(t: clock.t, bars: bars),
          willChange: true,
        ),
      ),
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  _EqualizerPainter({required this.t, required this.bars});

  final double t;
  final int bars;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 4.0;
    const barW = 3.0;
    final total = bars * barW + (bars - 1) * gap;
    final x0 = (size.width - total) / 2;
    final baseline = size.height * 0.62;

    for (var i = 0; i < bars; i++) {
      final u = (math.sin(i * 12.9898) * 43758.5453).abs() % 1.0;
      final amp = 0.30 + 0.70 * u;
      final cycles = 5 + (u * 6).round();
      final h = 3 + 22 * amp * math.sin(2 * math.pi * (t * cycles * 3 + i * 0.13)).abs();
      final x = x0 + i * (barW + gap);
      final color = Color.lerp(AiPalette.neonSoft, AiPalette.neon, amp)!;

      // Nur — chiziq ortidagi kengroq shaffof qatlam (blur o'rniga: 22 ta
      // chiziqqa 22 ta offscreen blur juda qimmat edi).
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 2, baseline - h - 2, barW + 4, h + 4),
          const Radius.circular(4),
        ),
        Paint()..color = color.withValues(alpha: 0.22),
      );
      // Asosiy chiziq
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, baseline - h, barW, h), const Radius.circular(2)),
        Paint()..color = color,
      );
      // Aks — pastda xiralashib yo'qoladi
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, baseline + 2, barW, h * 0.42), const Radius.circular(2)),
        Paint()..color = color.withValues(alpha: 0.20),
      );
    }
  }

  @override
  bool shouldRepaint(_EqualizerPainter old) => old.t != t;
}

// ─────────────────────────────────────────────────────────────────────
// 4. Header "terisi" — AppBar AI rejimiga o'tganda ustiga chiziladi
// ─────────────────────────────────────────────────────────────────────

/// AppBar `flexibleSpace` sifatida ishlatiladi: neon panjara, pastki
/// yorug' chegara va sekin o'tuvchi skaner nuri.
class AiHeaderSkin extends StatelessWidget {
  const AiHeaderSkin({super.key, required this.clock, this.radius = 0});

  final AiSceneClock clock;

  /// Pastki burchak radiusi — AppBar shakli bilan bir xil bo'lishi shart,
  /// aks holda burchaklarda ochiq fon "tishlab" ko'rinadi.
  final double radius;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: clock,
        builder: (context, _) => CustomPaint(
          painter: _HeaderSkinPainter(t: clock.t, radius: radius),
          size: Size.infinite,
          willChange: true,
        ),
      ),
    );
  }
}

class _HeaderSkinPainter extends CustomPainter {
  _HeaderSkinPainter({required this.t, required this.radius});

  final double t;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rrect = RRect.fromRectAndCorners(
      Offset.zero & size,
      bottomLeft: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    );
    canvas.save();
    canvas.clipRRect(rrect);

    // Chuqur fon
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AiPalette.abyss, AiPalette.deep, AiPalette.mid],
        ).createShader(Offset.zero & size),
    );

    // Chapdagi nur dog'i
    _ChamberPainter.radialGlow(canvas, Offset(w * 0.16, h * 0.9), w * 0.42, AiPalette.neon, 0.16);

    // Skaner nuri — sekin chapdan o'ngga
    final sx = ((t * 3) % 1.0) * (w + 160) - 80;
    final band = Rect.fromLTWH(sx - 70, 0, 140, h);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AiPalette.neon.withValues(alpha: 0),
            AiPalette.neon.withValues(alpha: 0.09),
            AiPalette.neon.withValues(alpha: 0),
          ],
        ).createShader(band),
    );

    canvas.restore();

    // Pastki neon chegara
    final y = h - 1;
    canvas.drawLine(
      Offset(16, y),
      Offset(w - 16, y),
      Paint()
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          colors: [
            AiPalette.neon.withValues(alpha: 0),
            AiPalette.neon.withValues(alpha: 0.85),
            AiPalette.neon.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(16, y - 1, w - 32, 2)),
    );
  }

  @override
  bool shouldRepaint(_HeaderSkinPainter old) => old.t != t || old.radius != radius;
}

/// Header'dagi brend belgisi o'rniga turadigan aylanuvchi 3D yadro nishoni.
class AiHeaderMark extends StatelessWidget {
  const AiHeaderMark({super.key, required this.clock, this.size = 38});

  final AiSceneClock clock;
  final double size;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: clock,
        builder: (context, _) => CustomPaint(
          size: Size(size, size),
          painter: _HeaderMarkPainter(t: clock.t),
          willChange: true,
        ),
      ),
    );
  }
}

class _HeaderMarkPainter extends CustomPainter {
  _HeaderMarkPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.42;

    // Tashqi olti burchak — sekin aylanadi
    void hex(double rad, double rot, Color color, double width, double alpha) {
      final p = Path();
      for (var i = 0; i <= 6; i++) {
        final a = i / 6 * 2 * math.pi + rot;
        final pt = c + Offset(math.cos(a), math.sin(a)) * rad;
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeJoin = StrokeJoin.round
          ..color = color.withValues(alpha: alpha),
      );
    }

    hex(r, 2 * math.pi * t * 1.5, AiPalette.neon, 1.4, 0.85);
    hex(r * 0.66, -2 * math.pi * t * 2.5, AiPalette.neonSoft, 1.0, 0.55);

    // Ichki yadro
    _ChamberPainter.radialGlow(canvas, c, r * 0.9, AiPalette.neon, 0.55);
    canvas.drawCircle(
      c,
      r * 0.26 * (1 + 0.10 * math.sin(2 * math.pi * t * 8)),
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, AiPalette.neon, AiPalette.neonDeep],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.3)),
    );
  }

  @override
  bool shouldRepaint(_HeaderMarkPainter old) => old.t != t;
}
