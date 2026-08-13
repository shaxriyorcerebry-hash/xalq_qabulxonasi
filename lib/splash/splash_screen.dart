import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import 'medal.dart';

/// Rasmiy, vazmin splash — «XALQ QABULXONASI» medali **bo'lak-bo'lak
/// yig'iladi**: tanga ramka zarb qilinadi → bayroq lentalari yoziladi →
/// markazga davlat gerbi qo'nadi → «XALQ» tushadi → «QABULXONASI» yoy bo'ylab
/// ko'tariladi. Yakunda [Medal] to'liq yig'ilgan holatda qoladi — bu ilovaning
/// logotipi (login ekranida ham aynan shu ishlatiladi).
///
/// Fonda Al-Buxoriy majmuasi rasmi, uning ustida login ekrani bilan bir xil
/// to'q ko'k gradient parda bor. Miltillash/yaltirash effektlari yo'q.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  /// Yig'ilish davomiyligi · yig'ilgach ushlab turish · login'ga uzatish.
  static const Duration _timeline = Duration(milliseconds: 3400);
  static const Duration _hold = Duration(milliseconds: 500);
  static const Duration _exitDuration = Duration(milliseconds: 520);

  late final AnimationController _main = AnimationController(
    vsync: this,
    duration: _timeline,
  );

  /// Chiqish (uzatish) animatsiyasi — **alohida** kontroller.
  /// Ilgari u asosiy vaqt chizig'i ichida edi va uchishdan keyin `_hold`
  /// kutilardi → logo yuqorida **qotib** turardi. Endi: yig'iladi → ushlanadi
  /// → uchadi → **darhol** login ochiladi (bo'sh kutish yo'q).
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: _exitDuration,
  );

  // ── Bosqichlar ────────────────────────────────────────────────────
  // Fon animatsiyasi yo'q — u native launch ekrani bilan bir xil rangda,
  // shuning uchun medal darhol yig'ila boshlaydi.
  late final CurvedAnimation _ring = _seg(0.02, 0.24);
  late final CurvedAnimation _ribbon = _seg(0.20, 0.44);
  late final CurvedAnimation _emblem = _seg(0.38, 0.67);
  // Matn bosqichlari chiziqli — egri chiziq har harfga alohida qo'llanadi.
  late final CurvedAnimation _banner = _seg(0.61, 0.85, Curves.linear);
  late final CurvedAnimation _arc = _seg(0.70, 0.96, Curves.linear);
  late final CurvedAnimation _settle = _seg(0.88, 1.00, Curves.easeOut);

  /// Yig'ilgan logotip **login ekranidagi joyiga** uchadi: kichrayadi va
  /// yuqoriga suriladi. Tugashi bilan login pastdan ko'tariladi.
  late final CurvedAnimation _handoff = CurvedAnimation(
    parent: _exit,
    curve: Curves.easeInOutCubic,
  );

  CurvedAnimation _seg(
    double from,
    double to, [
    Curve curve = Curves.easeInOutCubic,
  ]) => CurvedAnimation(
    parent: _main,
    curve: Interval(from, to, curve: curve),
  );

  bool _started = false;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Gerb vektorini oldindan tayyorlaymiz — logotip chizilganda va login'ga
    // o'tganda kadr tushmasin.
    Medal.precache();

    // Accessibility: "harakatni kamaytirish" yoqilgan bo'lsa — animatsiyasiz,
    // to'g'ridan-to'g'ri yakuniy (to'liq yig'ilgan) holat.
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _main.value = 1.0;
      _exit.value = 1.0;
      Future.delayed(_hold, _finish);
      return;
    }

    // Yig'ilish → qisqa ushlab turish → uzatish (uchish) → darhol login.
    _exit.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _main.addStatusListener((s) {
      if (s != AnimationStatus.completed) return;
      Future.delayed(_hold, () {
        if (mounted) _exit.forward();
      });
    });
    _main.forward();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    // Bosqich egriliklari ota-kontrollerlardan **oldin** tashlanadi: har biri
    // konstruktorda `_main`/`_exit` ga status listener qo'shgan va uni faqat
    // shu yerda yechadi.
    _ring.dispose();
    _ribbon.dispose();
    _emblem.dispose();
    _banner.dispose();
    _arc.dispose();
    _settle.dispose();
    _handoff.dispose();
    _main.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        // Fon SOBIT — animatsiyadan TASHQARIDA qurilib, har kadrda qayta
        // yaratilmaydi (ilova birinchi taassuroti — jank bo'lmasligi kerak).
        // Faqat medal + matn `AnimatedBuilder` ichida jonlanadi.
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _SplashBackground(),
            AnimatedBuilder(
              animation: Listenable.merge([_main, _exit]),
              builder: (context, _) => _animatedContent(app),
            ),
          ],
        ),
      ),
    );
  }

  Widget _animatedContent(AppState app) {
    return SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              // Yig'ilish paytidagi katta medal, ekran o'lchamiga moslashadi.
              final d = (math.min(box.maxWidth, box.maxHeight) * 0.52).clamp(
                170.0,
                260.0,
              );
              final h = _handoff.value;

              // ── Uzatish (handoff) ───────────────────────────────────────
              // Medal login ekranidagi **aynan o'sha** o'lcham va nuqtaga
              // boradi. Ikkala ekran ham `Medal.loginTopFraction` dan
              // foydalanadi, shuning uchun o'tishda logotip qimirlamaydi.
              final medalSize = d + (Medal.loginSize - d) * h;

              // Boshlang'ich holat: medal yuqoridan ~22% da (matn uchun joy).
              final topStart = box.maxHeight * 0.22;
              final topEnd = box.maxHeight * Medal.loginTopFraction;
              final top = topStart + (topEnd - topStart) * h;

              return Stack(
                children: [
                  Positioned(
                    top: top,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        RepaintBoundary(
                          child: Medal(
                            size: medalSize,
                            ring: _ring.value,
                            ribbon: _ribbon.value,
                            emblem: _emblem.value,
                            banner: _banner.value,
                            arc: _arc.value,
                          ),
                        ),
                        SizedBox(height: d * 0.14),
                        Opacity(
                          // Uzatish boshlanganda tashkilot nomi so'nadi —
                          // login ekranida o'z matni bor.
                          opacity: (_settle.value * (1 - h)).clamp(0.0, 1.0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              app.t.orgFullNameRegional,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
  }
}

/// Splash foni — SOBIT: to'q ko'k asos + 50% Al-Buxoriy rasmi + yarim shaffof
/// ko'k parda. Animatsiyadan tashqarida bir marta quriladi (har kadrda emas).
class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.navyDeep),
          Opacity(
            key: const ValueKey('splash-background-image-opacity'),
            opacity: 0.5,
            child: Image.asset(
              'assets/images/Al_Buxoriy.png',
              key: const ValueKey('splash-background-image'),
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          const DecoratedBox(
            key: ValueKey('splash-blue-overlay'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x990E3A6B), Color(0xA60A2A50), Color(0xB3071A33)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
