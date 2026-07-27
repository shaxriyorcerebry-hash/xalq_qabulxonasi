import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../services/gemini_live_service.dart';
import '../widgets/animations.dart';

/// AI maslahatchi — **faqat ovozli** (info_kiosk «AI maslahatchi» dizayni).
///
/// Ekran markazida jonli, yarim-shaffof «slime» shar turadi: uni bosib gapiring,
/// maslahatchi ovoz bilan javob beradi; suhbat sharning ostida suzuvchi matn
/// bilan takrorlanadi. Yozishuv (matn kiritish) yo'q — oqim sof ovozli.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> with SingleTickerProviderStateMixin {
  /// 6s master soat — slime, to'lqin va uchqunlar shu siklga bog'langan.
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final GeminiLiveService _live = GeminiLiveService();

  /// Suhbat ochiqmi (shar bosilganda boshlanadi/tugaydi).
  bool _active = false;

  /// Shu ekranда suhbat necha marta boshlangani. Birinchisida maslahatchi
  /// **salomlashadi**, keyingilarida faqat qisqa savol beradi (takroriy
  /// salomlashish g'ashga tegmasin).
  int _sessionCount = 0;

  @override
  void initState() {
    super.initState();
    _live.addListener(_onLive);
  }

  @override
  void dispose() {
    _clock.dispose();
    _live.removeListener(_onLive);
    _live.dispose();
    super.dispose();
  }

  void _onLive() {
    if (mounted) setState(() {});
  }

  VoiceState get _voice => _active ? _live.state : VoiceState.idle;

  String _status(Tr t) {
    if (_active && _live.state == VoiceState.error) return _errorText(t);
    return switch (_voice) {
      VoiceState.idle => _active ? t.aiTapToStop : t.aiTapToSpeak,
      VoiceState.connecting => t.voiceConnecting,
      VoiceState.listening => t.voiceListening,
      VoiceState.thinking => t.aiThinking,
      VoiceState.speaking => t.voiceSpeaking,
      VoiceState.error => t.voiceError,
    };
  }

  String _errorText(Tr t) => switch (_live.errorKind) {
        VoiceErrorKind.micDenied => t.voiceMicDenied,
        VoiceErrorKind.unavailable => t.voiceUnavailable,
        VoiceErrorKind.auth => t.voiceAuthError,
        VoiceErrorKind.generic => _live.error ?? t.voiceError,
      };

  // ── Suhbatni boshlash/tugatish ────────────────────────────────────

  Future<void> _toggle(AppState app) async {
    if (_active) {
      await _live.stop();
      if (!mounted) return;
      setState(() => _active = false);
    } else {
      final first = _sessionCount == 0;
      setState(() {
        _active = true;
        _sessionCount++;
      });
      await _live.start(
        systemInstruction: _persona(app.lang),
        openingPrompt: _opening(first),
      );
    }
  }

  /// Sessiya boshida maslahatchi birinchi bo'lib nima deydi.
  /// Birinchi marta — salomlashadi; keyingi safar — faqat qisqa savol.
  String _opening(bool first) => first
      ? 'Suhbat boshlandi. Fuqaroni qisqa salomlab, nima bo\'yicha yordam bera '
          'olishingni BITTA gapda ayt. Savol berma, ortiqcha gapirma.'
      : 'Suhbat qayta boshlandi. Salomlashma — faqat qisqa qilib '
          '«Qanday savolingiz bor?» ma\'nosida BITTA qisqa gap ayt.';

  /// Gemini uchun rol — qisqa, og'zaki, kerak bo'lsa arizaga yo'naltiradi.
  String _persona(Lang lang) {
    const langName = {Lang.uz: "o'zbek", Lang.ru: 'rus', Lang.en: 'ingliz'};
    return 'Sen — Xalq qabulxonasi ilovasining ovozli maslahatchisisan. '
        'Fuqarolarga murojaat, ariza, navbat va davlat xizmatlari bo\'yicha '
        'yordam berasan. Foydalanuvchi tili — ${langName[lang]}; u boshqa tilga '
        'o\'tsa, sen ham o\'sha tilda javob ber. Javoblaring qisqa va og\'zaki '
        'bo\'lsin (2-3 gap). Ro\'yxat yoki belgilardan foydalanma. Aniq bilmasang, '
        'taxmin qilma — masalani rasmiy ariza orqali yuborishni taklif qil.';
  }

  // ── Suzuvchi transkript ───────────────────────────────────────────

  String? get _question {
    if (!_active) return null;
    if (_live.userPartial.isNotEmpty) return _live.userPartial;
    for (final turn in _live.turns.reversed) {
      if (turn.fromUser) return turn.text;
    }
    return null;
  }

  String? get _answer {
    if (!_active) return null;
    if (_live.aiPartial.isNotEmpty) return _live.aiPartial;
    final last = _live.turns.isNotEmpty ? _live.turns.last : null;
    return (last != null && !last.fromUser) ? last.text : null;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      // Sharni ajratib turadigan yumshoq radial fon (mavzuga mos).
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.35),
          radius: 1.1,
          colors: [
            scheme.primary.withValues(alpha: isDark ? 0.16 : 0.08),
            scheme.surface.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final orbSize = (math.min(box.maxWidth, box.maxHeight) * 0.60).clamp(190.0, 300.0);
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 28),
                    _SlimeOrb(
                      clock: _clock,
                      status: _voice,
                      size: orbSize,
                      color: scheme.primary,
                      onTap: () => _toggle(app),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 34,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _voice == VoiceState.listening
                            ? _WaveBars(clock: _clock, color: scheme.primary)
                            : const SizedBox(width: double.infinity),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Padding(
                        key: ValueKey(_status(t)),
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          _status(t),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: _live.state == VoiceState.error && _active
                                ? scheme.error
                                : scheme.primary,
                          ),
                        ),
                      ),
                    ),
                    if (_active && _live.state == VoiceState.error) ...[
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => _live.start(
                          systemInstruction: _persona(app.lang),
                          openingPrompt: _opening(_sessionCount <= 1),
                        ),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(t.voiceRetry),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      child: _ExchangeText(
                        question: _question,
                        answer: _answer,
                        intro: t.aiOrbIntro,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Suzuvchi transkript — panelsiz, pufaksiz: savol tinch, javob yirik matn.
class _ExchangeText extends StatelessWidget {
  const _ExchangeText({
    required this.question,
    required this.answer,
    required this.intro,
    required this.scheme,
  });

  final String? question;
  final String? answer;
  final String intro;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    if (question == null && answer == null) {
      return Text(
        intro,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15.5, height: 1.5, color: scheme.onSurface.withValues(alpha: 0.6)),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (question != null)
          Text(
            '“$question”',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15, fontStyle: FontStyle.italic, color: scheme.onSurface.withValues(alpha: 0.55)),
          ),
        if (question != null && answer != null) const SizedBox(height: 14),
        if (answer != null)
          Text(
            answer!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, height: 1.5, fontWeight: FontWeight.w600, color: scheme.onSurface),
          ),
      ],
    );
  }
}

/// Ekranning jonli yuragi: qatlamli yarim-shaffof bloblar chekkasi organik
/// tebranadi. Amplituda va temp ovoz holatiga ergashadi.
class _SlimeOrb extends StatelessWidget {
  const _SlimeOrb({
    required this.clock,
    required this.status,
    required this.size,
    required this.color,
    required this.onTap,
  });

  final Animation<double> clock;
  final VoiceState status;
  final double size;
  final Color color;
  final VoidCallback onTap;

  IconData get _icon => switch (status) {
        VoiceState.idle => Icons.mic_none_rounded,
        VoiceState.connecting => Icons.wifi_tethering_rounded,
        VoiceState.listening => Icons.mic_rounded,
        VoiceState.thinking => Icons.auto_awesome_rounded,
        VoiceState.speaking => Icons.graphic_eq_rounded,
        VoiceState.error => Icons.mic_off_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Pressable(
        pressedScale: 0.95,
        // Shar har kadrda qayta chiziladi — qolgan ekranni band qilmasin.
        child: RepaintBoundary(
          child: AnimatedBuilder(
          animation: clock,
          builder: (context, _) {
            final t = clock.value;
            return SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(size, size),
                    painter: _SlimePainter(t: t, status: status, primary: color),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
                    child: Icon(
                      _icon,
                      key: ValueKey(_icon),
                      color: Colors.white.withValues(alpha: 0.94),
                      size: size * 0.19,
                      shadows: const [Shadow(color: Color(0x662563EB), blurRadius: 24)],
                    ),
                  ),
                ],
              ),
            );
          },
          ),
        ),
      ),
    );
  }
}

class _SlimePainter extends CustomPainter {
  _SlimePainter({required this.t, required this.status, required this.primary});

  final double t;
  final VoiceState status;
  final Color primary;

  int get _tempo => switch (status) {
        VoiceState.idle || VoiceState.error => 1,
        VoiceState.connecting => 3,
        VoiceState.listening => 2,
        VoiceState.thinking => 3,
        VoiceState.speaking => 4,
      };

  double get _amp => switch (status) {
        VoiceState.idle || VoiceState.error => 0.062,
        VoiceState.connecting => 0.070,
        VoiceState.listening => 0.095,
        VoiceState.thinking => 0.075,
        VoiceState.speaking => 0.115,
      };

  Path _blob(Offset c, double r, double amp, double phase) {
    final tt = t * _tempo;
    final path = Path();
    // 80 nuqta yumshoq blob uchun yetarli (140 → 80: eski qurilmalarda
    // kadr vaqti sezilarli qisqaradi, ko'z bilan farqi bilinmaydi).
    const n = 80;
    for (var i = 0; i <= n; i++) {
      final th = i / n * 2 * math.pi;
      final w1 = math.sin(3 * th + 2 * math.pi * tt + phase);
      final w2 = math.sin(5 * th - 2 * math.pi * 2 * tt + phase * 1.7);
      final w3 = math.sin(2 * th + 2 * math.pi * tt + phase * 2.3);
      final rr = r * (1 + amp * (0.55 * w1 + 0.28 * w2 + 0.35 * w3));
      final p = c + Offset(math.cos(th), math.sin(th)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.30;
    final active = status != VoiceState.idle && status != VoiceState.error;

    // Tinglash paytida sonar to'lqinlari.
    if (status == VoiceState.listening) {
      for (var i = 0; i < 3; i++) {
        final p = (t * 2 + i / 3) % 1.0;
        canvas.drawCircle(
          c,
          r * (1.15 + p * 0.55),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = const Color(0xFF7FB2E8).withValues(alpha: (1 - p) * 0.36),
        );
      }
    }

    final front = _blob(c, r, _amp, 0);

    canvas.drawPath(
      front,
      Paint()
        ..color = primary.withValues(alpha: active ? 0.50 : 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.28),
    );

    canvas.drawPath(
      _blob(c, r * 1.12, _amp * 1.25, math.pi / 2),
      Paint()..color = const Color(0xFF7FB2E8).withValues(alpha: 0.16),
    );
    canvas.drawPath(
      _blob(c, r * 1.05, _amp * 1.1, math.pi),
      Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.20),
    );

    canvas.drawPath(
      front,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          colors: [
            const Color(0xFF9DC6F5).withValues(alpha: 0.72),
            primary.withValues(alpha: 0.46),
            const Color(0xFF16346E).withValues(alpha: 0.58),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.25)),
    );

    canvas.drawPath(
      front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.40),
    );

    // "Ho'l" ko'rinish uchun suzuvchi yorug'lik dog'lari.
    final hi = c +
        Offset(
          -r * 0.34 + math.sin(2 * math.pi * t) * r * 0.06,
          -r * 0.40 + math.cos(2 * math.pi * t) * r * 0.05,
        );
    canvas.drawCircle(
      hi,
      r * 0.30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.16),
    );
    canvas.drawCircle(
      hi + Offset(r * 0.10, r * 0.06),
      r * 0.10,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.05),
    );

    // Tana atrofida sekin aylanuvchi uchta uchqun.
    const sparks = [
      (rf: 1.30, speed: 1, phase: 0.0, size: 4.5, color: Color(0xFFB4D2F5)),
      (rf: 1.22, speed: -1, phase: 2.1, size: 3.5, color: Color(0xFF9CC8F0)),
      (rf: 1.38, speed: 1, phase: 4.2, size: 3.0, color: Color(0xFFE8D5A2)),
    ];
    for (final s in sparks) {
      final ang = 2 * math.pi * t * s.speed * _tempo + s.phase;
      final p = c + Offset(math.cos(ang), math.sin(ang)) * r * s.rf;
      canvas.drawCircle(p, s.size + 2.5, Paint()..color = s.color.withValues(alpha: 0.30));
      canvas.drawCircle(p, s.size, Paint()..color = s.color);
    }
  }

  @override
  bool shouldRepaint(_SlimePainter old) => old.t != t || old.status != status;
}

/// Shar ostidagi ingichka jonli ekvalayzer — «eshityapman» paytida.
class _WaveBars extends StatelessWidget {
  const _WaveBars({required this.clock, required this.color});

  final Animation<double> clock;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: clock,
        builder: (context, _) {
          final t = clock.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < 18; i++) ...[
                if (i > 0) const SizedBox(width: 3.5),
                _bar(i, t),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _bar(int i, double t) {
    // Har chiziqqa aniqlangan (deterministik) o'ziga xos amplituda va tezlik.
    final u = (math.sin(i * 12.9898) * 43758.5453).abs() % 1.0;
    final amp = 0.35 + 0.65 * u;
    final cycles = 6 + (u * 5).round();
    final h = 4 + 20 * amp * math.sin(2 * math.pi * (t * cycles + i * 0.13)).abs();
    return Container(
      width: 3.5,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: Color.lerp(color.withValues(alpha: 0.5), color, amp),
      ),
    );
  }
}
