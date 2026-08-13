import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../services/gemini_live_service.dart';
import '../../widgets/animations.dart';
import 'ai_visuals.dart';

/// AI maslahatchi — **faqat ovozli**.
///
/// Ekran ataylab ilovaning qolgan qismidan tubdan farq qiladi: oq kartalar
/// va rasmiy formalar o'rniga chuqur "kamera", perspektiv neon panjara va
/// markazda aylanuvchi 3D yadro. Fuqaro tabga o'tganda qisqa **kirish
/// animatsiyasi** o'ynaydi — sahna ufqdan yoyiladi, yadro yig'iladi va
/// HUD elementlari birin-ketin yoqiladi.
///
/// ⚠️ Foydalanuvchi aytgan gap ekranda **matn bo'lib ko'rsatilmaydi** —
/// oqim sof ovozli, ekranda faqat maslahatchining javobi qoladi.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.active = true});

  /// Tab ochiqmi. `false` bo'lganda animatsiya soatlari to'xtaydi
  /// (ekran `KeepAlive` ichida tirik qoladi, lekin kadr sarflamaydi),
  /// `true` ga qaytganda kirish animatsiyasi qaytadan o'ynaydi.
  final bool active;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> with TickerProviderStateMixin {
  /// Sahna soati — **o'ralmaydi**: aylanish hech qachon «qayta boshlanmaydi».
  late final AiSceneClock _clock = AiSceneClock(this);

  /// Bir martalik kirish ("boot") animatsiyasi.
  late final AnimationController _boot =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1450));

  late final GeminiLiveService _live = GeminiLiveService();

  /// Suhbat ochiqmi (yadro bosilganda boshlanadi/tugaydi).
  bool _active = false;

  /// Shu ekranda suhbat necha marta boshlangani. Birinchisida maslahatchi
  /// **salomlashadi**, keyingilarida faqat qisqa savol beradi.
  int _sessionCount = 0;

  @override
  void initState() {
    super.initState();
    _live.addListener(_onLive);
    if (widget.active) _enter();
  }

  @override
  void didUpdateWidget(covariant AiChatScreen old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    widget.active ? _enter() : _leave();
  }

  /// Tabga kirish — sahna qaytadan "yoqiladi".
  void _enter() {
    // Soat to'xtagan joyidan davom etadi (`start()` nolga qaytarmaydi).
    _clock.start();
    _boot.forward(from: 0);
  }

  void _leave() {
    // Sahifa surilib chiqib bo'lgach to'xtatiladi — chiqish paytida sahna
    // "muzlab" qolmasin. `boot` qiymati tiklanmaydi: keyingi kirishда
    // `forward(from: 0)` uni o'zi noldan boshlaydi.
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted && !widget.active) _clock.stop();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    _boot.dispose();
    _live.removeListener(_onLive);
    _live.dispose();
    super.dispose();
  }

  void _onLive() {
    if (mounted) setState(() {});
  }

  VoiceState get _voice => _active ? _live.state : VoiceState.idle;

  bool get _hasError => _active && _live.state == VoiceState.error;

  String _status(Tr t) {
    if (_hasError) return _errorText(t);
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

  /// Yadro markazidagi belgi — holatga qarab almashadi. Ikonkalar ataylab
  /// «texnik» oiladan (sensor / to'lqin), ilovaning qolgan qismidagi
  /// yumaloq Material ikonkalaridan farq qilsin.
  IconData get _glyph => switch (_voice) {
        VoiceState.idle => Icons.mic_none_rounded,
        VoiceState.connecting => Icons.sensors_rounded,
        VoiceState.listening => Icons.graphic_eq_rounded,
        VoiceState.thinking => Icons.blur_on_rounded,
        VoiceState.speaking => Icons.spatial_audio_off_rounded,
        VoiceState.error => Icons.mic_off_rounded,
      };

  /// Yadroning tirikligi — tempo, chekka amplitudasi va halo yorqinligi.
  AiPulse get _pulse => switch (_voice) {
        VoiceState.idle => const AiPulse(tempo: 0.85, amp: 0.055, glow: 0.30),
        VoiceState.error => const AiPulse(tempo: 0.6, amp: 0.045, glow: 0.18),
        VoiceState.connecting => const AiPulse(tempo: 2.2, amp: 0.070, glow: 0.55),
        VoiceState.listening => const AiPulse(tempo: 1.6, amp: 0.095, glow: 1.0, sonar: true),
        VoiceState.thinking => const AiPulse(tempo: 2.6, amp: 0.075, glow: 0.70),
        VoiceState.speaking => const AiPulse(tempo: 2.0, amp: 0.120, glow: 0.85),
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

  /// Ekranda faqat **maslahatchining** javobi ko'rinadi. Fuqaro aytgan gap
  /// (transkript) ataylab chiqarilmaydi.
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
    // Tempo faqat **sur'atni** o'zgartiradi — to'plangan faza saqlanadi,
    // shuning uchun holat almashganda aylanish sakramaydi.
    _clock.tempo = _pulse.tempo;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Sahna foni — butun ekranni qoplaydi (ilovaning umumiy naqsh foni
        // shu tabda ko'rinmaydi: fuqaro boshqa muhitga tushadi).
        AiChamberBackground(clock: _clock, boot: _boot),
        SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, box) {
              // Past ekranlarda (kichik telefonlar, gorizontal holat) sahna
              // siqiladi — yadro kichrayadi, bo'shliqlar qisqaradi. Aks holda
              // matn bloki ekrandan chiqib, scroll qilish kerak bo'lardi.
              final short = box.maxHeight < 640;
              final coreSize = (math.min(box.maxWidth, box.maxHeight) * (short ? 0.52 : 0.72))
                  .clamp(150.0, 330.0);
              final topGap = short ? 16.0 : 70.0;
              final midGap = short ? 26.0 : 60.0;
              // Suzuvchi bottom bar egallagan bo'y — kontent shu **ustida**
              // markazlashadi (ilgari oxirgi `SizedBox` bo'lgani uchun butun
              // blokni yuqoriga surib yuborardi).
              const barClearance = 96.0;
              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: barClearance),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, box.maxHeight - barClearance),
                  ),
                  // Planshetlarda matn butun kenglikka cho'zilmasin.
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: _Warp(
                    boot: _boot,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Yadro ekranning o'rta-pastiga tushadi.
                        SizedBox(height: topGap),
                        Pressable(
                          pressedScale: 0.94,
                          child: AiNeuralCore(
                            clock: _clock,
                            boot: _boot,
                            pulse: _pulse,
                            size: coreSize,
                            glyph: _glyph,
                            onTap: () => _toggle(app),
                          ),
                        ),
                        // Ekvalayzer faqat «eshityapman» holatida — qolganda
                        // joyi bo'sh qoladi, sahifa sakramaydi.
                        SizedBox(
                          height: 34,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: _voice == VoiceState.listening
                                ? AiEqualizer(clock: _clock)
                                : const SizedBox(width: double.infinity),
                          ),
                        ),
                        // Matn bloki yadrodan aniq ajralib, ekranning pastki
                        // yarmiga tushadi.
                        SizedBox(height: midGap),
                        _Stagger(
                          boot: _boot,
                          start: 0.70,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: AiStatusLine(
                              text: _status(t),
                              color: _hasError ? const Color(0xFFFF8A8A) : AiPalette.neon,
                            ),
                          ),
                        ),
                        if (_hasError) ...[
                          const SizedBox(height: 16),
                          _NeonButton(
                            icon: Icons.autorenew_rounded,
                            label: t.voiceRetry,
                            onTap: () => _live.start(
                              systemInstruction: _persona(app.lang),
                              openingPrompt: _opening(_sessionCount <= 1),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        _Stagger(
                          boot: _boot,
                          start: 0.78,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: AiHoloPanel(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 340),
                                transitionBuilder: (child, anim) => FadeTransition(
                                  opacity: anim,
                                  child: SizeTransition(
                                      sizeFactor: anim, alignment: Alignment.topCenter, child: child),
                                ),
                                // Matn tekis kulrang emas — yuqoridan pastga
                                // gologramma tovlanishi (moviy → firuza).
                                child: _answer == null
                                    ? _HoloText(
                                        t.aiOrbIntro,
                                        key: const ValueKey('intro'),
                                        from: AiPalette.neonSoft,
                                        to: AiPalette.neon,
                                        style: const TextStyle(fontSize: 15, height: 1.6, fontWeight: FontWeight.w500),
                                      )
                                    : _HoloText(
                                        _answer!,
                                        key: const ValueKey('answer'),
                                        from: Colors.white,
                                        to: AiPalette.neon,
                                        style: const TextStyle(
                                          fontSize: 17.5,
                                          height: 1.55,
                                          fontWeight: FontWeight.w600,
                                          shadows: [Shadow(color: Color(0x667FB0EA), blurRadius: 18)],
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Kirish chaqnashi — sahna "yoqilgandek" bo'ladi.
        _BootFlash(boot: _boot),
      ],
    );
  }
}

/// Gologramma matni — rang tekis emas, yuqoridan pastga ikki ohang orasida
/// tovlanadi (`ShaderMask`). Panel ramkasi olib tashlangani uchun matnning
/// o'zi «proyeksiya» hissini beradi.
class _HoloText extends StatelessWidget {
  const _HoloText(this.text, {super.key, required this.from, required this.to, required this.style});

  final String text;
  final Color from;
  final Color to;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [from, to],
      ).createShader(r),
      child: Text(
        text,
        textAlign: TextAlign.center,
        // ⚠️ `ShaderMask` matnni alfa-maska sifatida ishlatadi, shuning uchun
        // asosiy rang **oq** bo'lishi shart (aks holda gradient xiralashadi).
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Kirishda butun kontent perspektiv bilan chuqurlikdan ko'tariladi —
/// fuqaro boshqa interfeysga "tushib qolgandek" his qiladi.
class _Warp extends StatelessWidget {
  const _Warp({required this.boot, required this.child});

  final Animation<double> boot;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: boot,
      child: child,
      builder: (context, child) {
        final v = const Interval(0.10, 0.85, curve: Curves.easeOutCubic).transform(boot.value);
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0013)
          ..scaleByDouble(1 + (1 - v) * 0.16, 1 + (1 - v) * 0.16, 1.0, 1.0)
          ..rotateX((1 - v) * 0.26);
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform(transform: m, alignment: Alignment.center, child: child),
        );
      },
    );
  }
}

/// HUD bloklari ketma-ket "yoqiladi" — pastdan ko'tarilib, xiralikdan ochilib.
class _Stagger extends StatelessWidget {
  const _Stagger({required this.boot, required this.start, required this.child});

  final Animation<double> boot;
  final double start;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: boot,
      child: child,
      builder: (context, child) {
        final v = Interval(start, math.min(1.0, start + 0.30), curve: Curves.easeOutCubic).transform(boot.value);
        return Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
        );
      },
    );
  }
}

/// Sahna yoqilgan lahzadagi neon chaqnash.
class _BootFlash extends StatelessWidget {
  const _BootFlash({required this.boot});

  final Animation<double> boot;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: boot,
        builder: (context, _) {
          final v = const Interval(0.0, 0.42, curve: Curves.easeOut).transform(boot.value);
          if (v >= 1) return const SizedBox.shrink();
          return Opacity(
            opacity: (1 - v) * 0.55,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.15),
                  radius: 0.9,
                  colors: [Color(0xFFC3DCFF), Color(0x007FB0EA)],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }
}

/// Neon konturli tugma — xato holatidagi «qayta urinish» uchun.
class _NeonButton extends StatelessWidget {
  const _NeonButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          // Ramkasiz — to'ldirilgan neon tugma (ekrandagi qolgan bloklar ham
          // chegarasiz).
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: AiPalette.neon.withValues(alpha: 0.18),
            boxShadow: [BoxShadow(color: AiPalette.neon.withValues(alpha: 0.22), blurRadius: 20)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: AiPalette.neon),
              const SizedBox(width: 9),
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: AiPalette.neon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
