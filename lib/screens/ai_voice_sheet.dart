import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../services/gemini_live_service.dart';

/// Ovozli suhbat oynasi — Gemini Live bilan real vaqtda gaplashish.
///
/// Yopilganda suhbat transkriptini (`VoiceTurn` ro'yxati) qaytaradi, chat
/// ekrani uni oddiy xabar pufakchalari sifatida qo'shib qo'yadi.
class AiVoiceSheet extends StatefulWidget {
  const AiVoiceSheet({super.key});

  static Future<List<VoiceTurn>?> show(BuildContext context) {
    return showModalBottomSheet<List<VoiceTurn>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AiVoiceSheet(),
    );
  }

  @override
  State<AiVoiceSheet> createState() => _AiVoiceSheetState();
}

class _AiVoiceSheetState extends State<AiVoiceSheet> {
  late final GeminiLiveService _live = GeminiLiveService();

  @override
  void initState() {
    super.initState();
    _live.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _connect() async {
    final app = context.read<AppState>();
    await _live.start(systemInstruction: _persona(app.lang));
  }

  /// Gemini uchun rol — qisqa, og'zaki, kerak bo'lsa arizaga yo'naltiradi.
  String _persona(Lang lang) {
    const langName = {Lang.uz: "o'zbek", Lang.ru: 'rus', Lang.en: 'ingliz'};
    return 'Sen — Xalq qabulxonasi ilovasining ovozli maslahatchisisan. '
        'Fuqarolarga murojaat, ariza, navbat va davlat xizmatlari bo\'yicha '
        'yordam berasan. Foydalanuvchi tili — ${langName[lang]}; u boshqa tilga '
        'o\'tsa, sen ham o\'sha tilda javob ber. Javoblaring qisqa va og\'zaki '
        'bo\'lsin (2-3 gap), chunki ular ovoz orqali eshitiladi. Ro\'yxat yoki '
        'belgilardan foydalanma. Aniq bilmasang, taxmin qilma — masalani '
        'rasmiy ariza orqali yuborishni taklif qil.';
  }

  Future<void> _end() async {
    await _live.stop();
    if (!mounted) return;
    Navigator.of(context).pop(_live.turns);
  }

  @override
  void dispose() {
    _live.removeListener(_onChanged);
    _live.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final state = _live.state;

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t.voiceTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            _statusLabel(t, state),
            style: TextStyle(
              fontSize: 13,
              color: state == VoiceState.error
                  ? scheme.error
                  : scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          _VoiceOrb(state: state),
          const SizedBox(height: 24),
          if (_live.isTextModality)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                t.voiceTextModeHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          Expanded(child: _Transcript(live: _live, emptyHint: t.voiceHint)),
          if (state == VoiceState.error) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                _errorText(t),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: scheme.error),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _connect,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(t.voiceRetry),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              16,
              24,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _end,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: scheme.error,
                ),
                icon: const Icon(Icons.call_end_rounded, size: 20),
                label: Text(t.voiceEnd),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Xato turini foydalanuvchi tiliga o'giradi; noma'lum bo'lsa texnik tafsilot.
  String _errorText(Tr t) {
    switch (_live.errorKind) {
      case VoiceErrorKind.micDenied:
        return t.voiceMicDenied;
      case VoiceErrorKind.unavailable:
        return t.voiceUnavailable;
      case VoiceErrorKind.auth:
        return t.voiceAuthError;
      case VoiceErrorKind.generic:
        return _live.error ?? t.voiceError;
    }
  }

  String _statusLabel(Tr t, VoiceState s) {
    switch (s) {
      case VoiceState.connecting:
        return t.voiceConnecting;
      case VoiceState.listening:
        return t.voiceListening;
      case VoiceState.speaking:
        return t.voiceSpeaking;
      case VoiceState.error:
        return t.voiceError;
      case VoiceState.idle:
        return t.voiceEnded;
    }
  }
}

/// Holatga qarab pulsatsiyalanadigan doira — "eshityapti" / "gapiryapti".
class _VoiceOrb extends StatefulWidget {
  final VoiceState state;
  const _VoiceOrb({required this.state});

  @override
  State<_VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<_VoiceOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final speaking = widget.state == VoiceState.speaking;
    final active = widget.state == VoiceState.listening || speaking;
    final color = widget.state == VoiceState.error
        ? scheme.error
        : (speaking ? scheme.secondary : scheme.primary);

    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final pulse = active ? _c.value : 0.0;
        return SizedBox(
          width: 160,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 110 + pulse * 45,
                height: 110 + pulse * 45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.10 * (1 - pulse)),
                ),
              ),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.14),
                ),
                child: Icon(
                  speaking ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                  size: 40,
                  color: color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Jonli subtitr — tugallangan gaplar + hozir aytilayotgani.
class _Transcript extends StatelessWidget {
  final GeminiLiveService live;
  final String emptyHint;
  const _Transcript({required this.live, required this.emptyHint});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <_Line>[
      for (final turn in live.turns) _Line(turn.fromUser, turn.text, false),
      if (live.userPartial.isNotEmpty) _Line(true, live.userPartial, true),
      if (live.aiPartial.isNotEmpty) _Line(false, live.aiPartial, true),
    ];

    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            emptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final line = rows[rows.length - 1 - i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Align(
            alignment: line.fromUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                color: line.fromUser
                    ? scheme.primary.withValues(alpha: 0.10)
                    : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                line.text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.35,
                  color: scheme.onSurface.withValues(
                    alpha: line.partial ? 0.55 : 0.9,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Line {
  final bool fromUser;
  final String text;
  final bool partial;
  const _Line(this.fromUser, this.text, this.partial);
}
