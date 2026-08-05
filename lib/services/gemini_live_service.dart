import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
// `record` ham `IosAudioCategory` e'lon qiladi — bizga flutter_pcm_sound'niki kerak.
import 'package:record/record.dart' hide IosAudioCategory;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../api/voice_api.dart';
import '../models/models.dart';

/// Ovozli suhbat holati — UI shunga qarab orb/tugmalarni chizadi.
/// `thinking` — foydalanuvchi gapirib bo'ldi, javob (audio) kutilmoqda.
enum VoiceState { idle, connecting, listening, thinking, speaking, error }

/// Xato turi — UI uni foydalanuvchi tiliga o'giradi (`error` — texnik tafsilot).
enum VoiceErrorKind {
  /// Umumiy/noma'lum uzilish.
  generic,

  /// Mikrofonga ruxsat yo'q.
  micDenied,

  /// Ovoz xizmati ishlamayapti — masalan backend token'da `voice: "auto"`
  /// yuborgan va Gemini `1007 — No matching speaker voice` bilan yopgan.
  unavailable,

  /// Token yaroqsiz/eskirgan (`1008`).
  auth,
}

/// Suhbatning bir gapi (transkript) — kim aytgani bilan.
class VoiceTurn {
  final bool fromUser;
  final String text;
  const VoiceTurn({required this.fromUser, required this.text});
}

/// Gemini Live bilan real-time ovozli suhbat.
///
/// Oqim:
///   mikrofon (PCM16 16 kHz) → WebSocket `realtimeInput`
///   ← `serverContent.modelTurn` (PCM16 24 kHz) → dinamik
///
/// Gapirish navbati: foydalanuvchi gapirib bo'lgach (jimlik) ilova o'zi
/// `audioStreamEnd` yuboradi (`_detectTurnEnd`) — "push to talk" kerak emas.
/// Ephemeral token endpoint'ida server avtomatik VAD ishlamagani uchun shu
/// zarur. AI gapirayotganда foydalanuvchi gapirsa server `interrupted` beradi.
///
/// Kalit ilovada saqlanmaydi: har sessiya uchun backend'dan ephemeral
/// token olinadi (`VoiceApi`).
class GeminiLiveService extends ChangeNotifier {
  GeminiLiveService({VoiceApi? api}) : _api = api ?? VoiceApi();

  final VoiceApi _api;

  static const _wsHost = 'generativelanguage.googleapis.com';
  /// Ephemeral token (`auth_tokens/…`) faqat *Constrained* RPC metodi bilan
  /// ishlaydi — oddiy `BidiGenerateContent` 401 qaytaradi.
  static const _wsPath =
      '/ws/google.ai.generativelanguage.v1alpha.GenerativeService'
      '.BidiGenerateContentConstrained';

  /// Gemini Live kirish/chiqish formatlari — qat'iy belgilangan:
  /// kirish 16 kHz, chiqish 24 kHz, ikkalasi ham PCM16 mono.
  static const _micSampleRate = 16000;
  static const _playSampleRate = 24000;

  /// Feed callback shu qiymatdan pastga tushganda chaqiriladi (≈0.33 s).
  static const _feedThreshold = 8000;

  /// ⚠️ Mijoz tomonда nutq tugashini aniqlash. Ephemeral token (`Constrained`)
  /// endpoint'ида server **avtomatik VAD** turn-end'ни ishga tushirmaydi
  /// (jonli tekshirildi: `audioStreamEnd` yuborilsa darhol javob keladi,
  /// aks holda cheksiz "tinglayapman"). Shuning uchun jimlikni o'zimiz sezib
  /// `realtimeInput.audioStreamEnd` yuboramiz — sessiya ochiq qoladi, keyingi
  /// gap ham shu tarzda ishlaydi.
  static const _silenceThreshold = 600; // int16 RMS — bundan past = jimlik
  static const _endSilenceMs = 900; // shuncha jimlikdan keyin navbat tugadi
  static const _minSpeechMs = 250; // shu qadar gapirmaguncha commit yo'q

  /// ⚡ **Barge-in**: AI gapirayotganda ham mikrofon **ochiq** turadi — foydalanuvchi
  /// gapni bo'lib yangi savol bera oladi. Lekin dinamikdagi ovoz mikrofonga
  /// qaytadi, shuning uchun bu paytda **balandroq ostona** qo'llanadi: qurilma
  /// AEC'sidan keyingi aks-sado bundan past bo'ladi, haqiqiy nutq esa o'tadi.
  static const _bargeInThreshold = 1800; // int16 RMS (jimlik ostonasi 600)

  /// Barge-in tan olinishi uchun shuncha vaqt baland nutq kerak (tasodifiy
  /// shovqin javobni bo'lib yubormasin).
  static const _bargeInMs = 280.0;

  /// AI gapirayotganda to'plangan baland nutq davomiyligi.
  double _bargeMs = 0;

  /// Nutq/jimlik hisoblagichlari (har navbatdan keyin nollanadi).
  bool _heardSpeech = false;
  double _speechMs = 0;
  double _silenceMs = 0;

  WebSocketChannel? _ws;
  StreamSubscription<dynamic>? _wsSub;
  StreamSubscription<Uint8List>? _micSub;
  AudioRecorder? _recorder;
  bool _playerReady = false;
  bool _closing = false;

  /// O'ynatilishi kutayotgan namunalar (int16). `ListQueue` (dumaloq bufer) —
  /// old tomondan olish O(1). Oddiy `List` da `removeRange(0, …)` qolgan barcha
  /// namunalarni surardi (O(n)); audio o'ynatishdan tez kelsa navbat o'sib,
  /// har chaqiruv qimmatlashib, ovoz suhbatida jank berardi.
  final ListQueue<int> _playQueue = ListQueue<int>();

  VoiceState _state = VoiceState.idle;
  VoiceState get state => _state;

  String? _error;
  String? get error => _error;

  VoiceErrorKind _errorKind = VoiceErrorKind.generic;
  VoiceErrorKind get errorKind => _errorKind;

  /// Joriy (hali tugallanmagan) transkriptlar.
  String _userPartial = '';
  String _aiPartial = '';
  String get userPartial => _userPartial;
  String get aiPartial => _aiPartial;

  final List<VoiceTurn> _turns = [];
  List<VoiceTurn> get turns => List.unmodifiable(_turns);

  /// `TEXT` rejimida server javobi matn bo'ladi — UI ogohlantirish ko'rsatadi.
  VoiceToken? _token;
  VoiceToken? get token => _token;
  bool get isTextModality => _token != null && !_token!.isAudio;

  bool get isActive => _state != VoiceState.idle && _state != VoiceState.error;

  void _setState(VoiceState s) {
    if (_state == s) return;
    _state = s;
    notifyListeners();
  }

  void _fail(String message, {VoiceErrorKind kind = VoiceErrorKind.generic}) {
    _error = message;
    _errorKind = kind;
    _setState(VoiceState.error);
    unawaited(stop(keepError: true));
  }

  // ── Sessiya ──────────────────────────────────────────────────────

  /// Sessiya ochilgach modelga yuboriladigan "boshlang'ich turtki" — model
  /// foydalanuvchi gapirishidan **oldin** birinchi bo'lib gapiradi
  /// (salomlashish yoki qisqa savol). Transkriptga tushmaydi.
  String? _openingPrompt;

  /// Mikrofon ruxsati → token → WebSocket → setup → mikrofon oqimi.
  ///
  /// [openingPrompt] berilsa — sessiya tayyor bo'lishi bilan model shu
  /// ko'rsatma asosida **birinchi bo'lib** gapiradi.
  Future<void> start({String? systemInstruction, String? openingPrompt}) async {
    if (isActive) return;
    _openingPrompt = openingPrompt;
    _error = null;
    _closing = false;
    _userPartial = '';
    _aiPartial = '';
    _resetVad();
    _setState(VoiceState.connecting);

    final recorder = AudioRecorder();
    _recorder = recorder;
    if (!await recorder.hasPermission()) {
      _fail('Mikrofonga ruxsat berilmadi', kind: VoiceErrorKind.micDenied);
      return;
    }

    final VoiceToken tok;
    try {
      tok = await _api.fetchToken();
    } catch (e) {
      _fail(e is Exception ? '$e'.replaceFirst('ApiException', 'Server') : '$e');
      return;
    }
    _token = tok;

    try {
      await _openSocket(tok, systemInstruction: systemInstruction);
      await _startPlayer();
      await _startMic(recorder);
    } catch (e) {
      _fail('Ulanib bo\'lmadi: $e');
      return;
    }
    if (_state == VoiceState.connecting) _setState(VoiceState.listening);
  }

  Future<void> _openSocket(VoiceToken tok, {String? systemInstruction}) async {
    // Ephemeral token `access_token` query parametri sifatida yuboriladi —
    // mobil WebSocket'da custom header ishonchli emas.
    // DIQQAT: `Uri(queryParameters: …)` tokendagi `/` ni `%2F` ga aylantiradi
    // va server ulanishni darhol yopadi. Token xom holda ketishi shart.
    final uri = Uri.parse('wss://$_wsHost$_wsPath?access_token=${tok.token}');
    final ws = WebSocketChannel.connect(uri);
    _ws = ws;
    await ws.ready;

    _wsSub = ws.stream.listen(
      _onMessage,
      onError: (Object e) {
        if (!_closing) _fail('Aloqa uzildi: $e');
      },
      onDone: () {
        if (_closing) return;
        // Yopilish sababi diagnostika uchun muhim.
        final code = ws.closeCode;
        final reason = ws.closeReason ?? '';
        final detail = 'Sessiya yopildi'
            '${code != null ? ' ($code)' : ''}'
            '${reason.isNotEmpty ? ': $reason' : ''}';

        // 1007 + "voice" → backend token'da `voice: "auto"` (yoki noto'g'ri ovoz);
        // Gemini ulanishni darhol yopadi. Ovoz xizmati vaqtincha ishlamayapti.
        final lower = reason.toLowerCase();
        if (code == 1007 && lower.contains('voice')) {
          _fail(detail, kind: VoiceErrorKind.unavailable);
        } else if (code == 1008) {
          _fail(detail, kind: VoiceErrorKind.auth);
        } else {
          _fail(detail);
        }
      },
      cancelOnError: true,
    );

    final speechConfig = <String, dynamic>{
      'voiceConfig': {
        // `effectiveVoice` — `auto`/bo'sh o'rniga yaroqli ovoz (token ovozni
        // qulflamagan bo'lsa yordam beradi; qulflagan bo'lsa server hal qiladi).
        'prebuiltVoiceConfig': {'voiceName': tok.effectiveVoice},
      },
      // `auto` bo'lsa tilni Gemini o'zi aniqlaydi.
      if (tok.languageCode != null) 'languageCode': tok.languageCode,
    };

    _send({
      'setup': {
        'model': tok.model,
        'generationConfig': {
          // Serverdan kelgan rejim (AUDIO — Gemini o'z ovozida gapiradi).
          'responseModalities': [tok.isAudio ? 'AUDIO' : 'TEXT'],
          if (tok.isAudio) 'speechConfig': speechConfig,
        },
        if (systemInstruction != null && systemInstruction.isNotEmpty)
          'systemInstruction': {
            'parts': [
              {'text': systemInstruction},
            ],
          },
        // Ikkala tomon transkripti — UI'da subtitr sifatida ko'rsatiladi.
        'inputAudioTranscription': <String, dynamic>{},
        'outputAudioTranscription': <String, dynamic>{},
      },
    });
  }

  void _send(Map<String, dynamic> payload) {
    final ws = _ws;
    if (ws == null || _closing) return;
    ws.sink.add(jsonEncode(payload));
  }

  // ── Mikrofon ─────────────────────────────────────────────────────

  Future<void> _startMic(AudioRecorder recorder) async {
    final stream = await recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _micSampleRate,
        numChannels: 1,
        // Dinamikdan chiqayotgan Gemini ovozi mikrofonga qaytib, uni o'zini
        // bo'lib yubormasligi uchun (AEC).
        echoCancel: true,
        noiseSuppress: true,
        // autoGain O'CHIQ: jimlikда shovqinni kuchaytirib, RMS ni ko'tarib
        // yuboradi va nutq-tugash aniqlashni buzadi.
        autoGain: false,
      ),
    );

    _micSub = stream.listen((chunk) {
      if (chunk.isEmpty) return;

      // ⚡ AI gapirayotganda mikrofon **ochiq** (barge-in), lekin faqat
      // haqiqiy nutq o'tkaziladi — dinamikdan qaytgan aks-sado emas.
      if (_state == VoiceState.speaking) {
        if (!_isBargeIn(chunk)) return; // aks-sado / jimlik → tashlab yuboriladi
        // Foydalanuvchi gapni bo'ldi: chalinayotgan javobni darhol to'xtatamiz
        // va navbatni unga beramiz (server ham `interrupted` yuboradi).
        _playQueue.clear();
        _aiPartial = '';
        _bargeMs = 0;
        _resetVad();
        _setState(VoiceState.listening);
      }

      // DIQQAT: eski `mediaChunks` maydoni endi qabul qilinmaydi — server
      // sessiyani 1007 kodi bilan yopadi ("media_chunks is deprecated").
      _send({
        'realtimeInput': {
          'audio': {
            'mimeType': 'audio/pcm;rate=$_micSampleRate',
            'data': base64Encode(chunk),
          },
        },
      });
      _detectTurnEnd(chunk);
    });
  }

  /// Jimlik asosida nutq tugashini aniqlaydi va `audioStreamEnd` yuboradi.
  /// Faqat *tinglash* holatida ishlaydi — AI gapirayotganда navbat yopilmaydi
  /// (uni server `interrupted`/`turnComplete` boshqaradi).
  void _detectTurnEnd(Uint8List chunk) {
    if (_state != VoiceState.listening) return;
    final samples = chunk.buffer.asInt16List(
      chunk.offsetInBytes,
      chunk.lengthInBytes ~/ 2,
    );
    if (samples.isEmpty) return;

    var sumSq = 0.0;
    for (final s in samples) {
      sumSq += s.toDouble() * s;
    }
    final rms = math.sqrt(sumSq / samples.length);
    final chunkMs = samples.length / _micSampleRate * 1000;

    if (rms >= _silenceThreshold) {
      _heardSpeech = true;
      _speechMs += chunkMs;
      _silenceMs = 0;
    } else if (_heardSpeech) {
      _silenceMs += chunkMs;
      if (_silenceMs >= _endSilenceMs && _speechMs >= _minSpeechMs) {
        // Navbat tugadi — Gemini javob berishni boshlaydi.
        _send({
          'realtimeInput': {'audioStreamEnd': true},
        });
        _resetVad();
        // Javob kelguncha "o'ylayapti" — foydalanuvchi kutayotganini bilsin.
        _setState(VoiceState.thinking);
      }
    }
  }

  void _resetVad() {
    _heardSpeech = false;
    _speechMs = 0;
    _silenceMs = 0;
  }

  /// Chunk'ning RMS (o'rtacha kvadrat) balandligi — int16 shkalasida.
  double _rms(Uint8List chunk) {
    final samples = chunk.buffer.asInt16List(chunk.offsetInBytes, chunk.lengthInBytes ~/ 2);
    if (samples.isEmpty) return 0;
    var sumSq = 0.0;
    for (final s in samples) {
      sumSq += s.toDouble() * s;
    }
    return math.sqrt(sumSq / samples.length);
  }

  /// AI gapirayotganda: bu chunk **haqiqiy nutqmi** (aks-sado emas)?
  ///
  /// Baland ovoz `_bargeInMs` davomida davom etsagina `true` — shunda bir
  /// lahzalik shovqin AI javobini bekorga bo'lib yubormaydi.
  bool _isBargeIn(Uint8List chunk) {
    final samples = chunk.lengthInBytes ~/ 2;
    final chunkMs = samples / _micSampleRate * 1000;
    if (_rms(chunk) >= _bargeInThreshold) {
      _bargeMs += chunkMs;
      return _bargeMs >= _bargeInMs;
    }
    _bargeMs = 0;
    return false;
  }

  // ── Dinamik ──────────────────────────────────────────────────────

  Future<void> _startPlayer() async {
    if (_playerReady) return;
    await FlutterPcmSound.setLogLevel(LogLevel.error);
    await FlutterPcmSound.setup(
      sampleRate: _playSampleRate,
      channelCount: 1,
      // Yozib olayotganda ham eshitilishi uchun.
      iosAudioCategory: IosAudioCategory.playAndRecord,
    );
    await FlutterPcmSound.setFeedThreshold(_feedThreshold);
    FlutterPcmSound.setFeedCallback(_onFeed);
    _playerReady = true;
    FlutterPcmSound.start();
  }

  /// Buferi bo'shashi bilan chaqiriladi. Navbat bo'sh bo'lsa jimlik beramiz —
  /// shunda "nasos" to'xtamaydi va keyingi javob darhol chalinadi.
  /// ⚠️ Bu **audio callback** — u har doim `feed()` bilan tugashi SHART.
  /// Aks holda pleyer keyingi marta so'ramaydi va **ovoz butunlay o'ladi**
  /// (jonli xato: 1-javobdan keyin faqat matn kelib, ovoz kelmay qolgan edi —
  /// `notifyListeners()` ichidagi istisno `feed()` gacha yetkazmagan).
  void _onFeed(int remainingFrames) {
    if (_closing || !_playerReady) return;
    const chunk = _feedThreshold;
    List<int> out;
    var drained = false;
    try {
      if (_playQueue.isEmpty) {
        out = List<int>.filled(2400, 0); // ≈0.1 s jimlik
        drained = _state == VoiceState.speaking;
      } else {
        final take = _playQueue.length < chunk ? _playQueue.length : chunk;
        // Old tomondan O(1) — har namuna `removeFirst` (ListQueue dumaloq bufer).
        out = List<int>.generate(take, (_) => _playQueue.removeFirst());
      }
    } catch (_) {
      out = List<int>.filled(2400, 0);
    }

    // Avval ovozni uzatamiz — "nasos" hech qachon to'xtamasin.
    try {
      FlutterPcmSound.feed(PcmArrayInt16.fromList(out));
    } catch (_) {
      // Pleyer yopilgan bo'lishi mumkin — sessiya baribir davom etadi.
    }

    // Holat o'zgarishi (UI qayta chizilishi) audio callback'dan TASHQARIDA —
    // undagi istisno ovoz oqimini buzmasin.
    if (drained) {
      scheduleMicrotask(() {
        if (_closing || _state != VoiceState.speaking) return;
        _bargeMs = 0;
        _resetVad();
        _setState(VoiceState.listening);
      });
    }
  }

  void _enqueueAudio(Uint8List bytes) {
    // PCM16 little-endian → int16 namunalar.
    final samples = bytes.buffer.asInt16List(
      bytes.offsetInBytes,
      bytes.lengthInBytes ~/ 2,
    );
    _playQueue.addAll(samples);
    _setState(VoiceState.speaking);
  }

  // ── Server xabarlari ─────────────────────────────────────────────

  Future<void> _onMessage(dynamic raw) async {
    final Map<String, dynamic> msg;
    try {
      if (raw is String) {
        msg = jsonDecode(raw) as Map<String, dynamic>;
      } else if (raw is List<int>) {
        msg = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
      } else {
        return;
      }
    } catch (_) {
      return;
    }

    if (msg.containsKey('setupComplete')) {
      _setState(VoiceState.listening);
      // Model birinchi bo'lib gapiradi (salom / qisqa savol). Bu matn
      // foydalanuvchi transkriptiga qo'shilmaydi — faqat turtki.
      final opening = _openingPrompt;
      if (opening != null && opening.isNotEmpty) {
        _openingPrompt = null;
        _send({
          'clientContent': {
            'turns': [
              {
                'role': 'user',
                'parts': [
                  {'text': opening},
                ],
              },
            ],
            'turnComplete': true,
          },
        });
        _setState(VoiceState.thinking);
      }
      return;
    }

    // Sessiya tugayapti (token muddati / server rotatsiyasi).
    if (msg.containsKey('goAway')) {
      await stop();
      return;
    }

    final content = msg['serverContent'];
    if (content is! Map) return;

    // Foydalanuvchi gapirib yubordi — chalinayotgan javobni darhol to'xtatamiz.
    if (content['interrupted'] == true) {
      _playQueue.clear();
      _aiPartial = '';
      _setState(VoiceState.listening);
      notifyListeners();
      return;
    }

    final inTr = content['inputTranscription'];
    if (inTr is Map && inTr['text'] != null) {
      _userPartial += '${inTr['text']}';
      notifyListeners();
    }

    final outTr = content['outputTranscription'];
    if (outTr is Map && outTr['text'] != null) {
      _aiPartial += '${outTr['text']}';
      notifyListeners();
    }

    final turn = content['modelTurn'];
    if (turn is Map && turn['parts'] is List) {
      for (final part in turn['parts'] as List) {
        if (part is! Map) continue;
        final inline = part['inlineData'];
        if (inline is Map && inline['data'] != null) {
          _enqueueAudio(base64Decode('${inline['data']}'));
        }
        // TEXT rejimi: ovoz o'rniga matn keladi (backend TTS varianti).
        final text = part['text'];
        if (text is String && text.isNotEmpty) {
          _aiPartial += text;
          notifyListeners();
        }
      }
    }

    if (content['turnComplete'] == true) {
      _commitTurns();
      // Javob audiosiz tugadi (masalan server xatosi) — "o'ylayapti"da
      // qotib qolmaymiz, tinglashga qaytamiz.
      if (_state == VoiceState.thinking && _playQueue.isEmpty) {
        _bargeMs = 0;
        _resetVad();
        _setState(VoiceState.listening);
      }
    }
  }

  void _commitTurns() {
    final user = _userPartial.trim();
    final ai = _aiPartial.trim();
    if (user.isNotEmpty) _turns.add(VoiceTurn(fromUser: true, text: user));
    if (ai.isNotEmpty) _turns.add(VoiceTurn(fromUser: false, text: ai));
    _userPartial = '';
    _aiPartial = '';
    notifyListeners();
  }

  // ── To'xtatish ───────────────────────────────────────────────────

  Future<void> stop({bool keepError = false}) async {
    if (_closing) return;
    _closing = true;

    _commitTurns();

    await _micSub?.cancel();
    _micSub = null;
    try {
      await _recorder?.stop();
    } catch (_) {}
    await _recorder?.dispose();
    _recorder = null;

    await _wsSub?.cancel();
    _wsSub = null;
    try {
      await _ws?.sink.close();
    } catch (_) {}
    _ws = null;

    _playQueue.clear();
    if (_playerReady) {
      FlutterPcmSound.setFeedCallback(null);
      try {
        await FlutterPcmSound.release();
      } catch (_) {}
      _playerReady = false;
    }

    if (!keepError) {
      _error = null;
      _setState(VoiceState.idle);
    }
    _closing = false;
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }
}
