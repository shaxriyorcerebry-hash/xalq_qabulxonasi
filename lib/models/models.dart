import '../core/l10n.dart';

// ── Qabul manzili (GET /kiosk/reception-points) ─────────────────────
// «Kim oldiga kiradi» — Prezident Xalq qabulxonasi (101, prefiks P) yoki
// Hokim qabuli (102, prefiks H). Navbat olishning BIRINCHI qadami.
// Talon raqami/prefiksi + xona aynan shu manzildan keladi (P-001, H-001).
class ReceptionPoint {
  final int id;
  final String nameUz;
  final String nameRu;
  final String? roomNumber;
  final String? ticketPrefix; // "P" | "H"
  final int sortOrder;

  /// `hokim` | `prezident` — online murojaat (`POST /applications`)
  /// `reception_target` maydoniga aynan shu yuboriladi.
  final String? receptionTarget;

  const ReceptionPoint({
    required this.id,
    required this.nameUz,
    required this.nameRu,
    this.roomNumber,
    this.ticketPrefix,
    this.sortOrder = 0,
    this.receptionTarget,
  });

  String name(Lang lang) => lang == Lang.ru ? nameRu : nameUz; // en → uz

  /// Backend `reception_target` bermasa — prefiksdan aniqlanadi (P → prezident).
  String get target => receptionTarget ?? (ticketPrefix == 'P' ? 'prezident' : 'hokim');

  factory ReceptionPoint.fromJson(Map<String, dynamic> j) => ReceptionPoint(
        id: j['id'] as int,
        nameUz: (j['name_uz'] ?? '') as String,
        nameRu: (j['name_ru'] ?? j['name_uz'] ?? '') as String,
        roomNumber: j['room_number']?.toString(),
        ticketPrefix: j['ticket_prefix'] as String?,
        sortOrder: (j['sort_order'] ?? 0) as int,
        receptionTarget: j['reception_target'] as String?,
      );
}

// ── Yo'nalish ichidagi masala (directions[].issues[]) ───────────────
class Issue {
  final int id;
  final String nameUz;
  final String nameRu;
  final int sortOrder;

  const Issue({required this.id, required this.nameUz, required this.nameRu, this.sortOrder = 0});

  String name(Lang lang) => lang == Lang.ru ? nameRu : nameUz; // en → uz

  factory Issue.fromJson(Map<String, dynamic> j) => Issue(
        id: j['id'] as int,
        nameUz: (j['name_uz'] ?? '') as String,
        nameRu: (j['name_ru'] ?? j['name_uz'] ?? '') as String,
        sortOrder: (j['sort_order'] ?? 0) as int,
      );
}

// ── Navbat yo'nalishi (GET /kiosk/directions) ───────────────────────
class Direction {
  final int id;
  final String nameUz;
  final String nameRu;
  final String? department;
  final String room; // room_number
  final int sortOrder;

  /// Yo'nalish ichidagi masalalar (backend `issues[]`). Bo'sh bo'lsa —
  /// fuqaro to'g'ridan-to'g'ri navbat oladi (masala tanlanmaydi).
  final List<Issue> issues;

  const Direction({
    required this.id,
    required this.nameUz,
    required this.nameRu,
    this.department,
    required this.room,
    this.sortOrder = 0,
    this.issues = const [],
  });

  String name(Lang lang) => lang == Lang.ru ? nameRu : nameUz; // en → uz

  factory Direction.fromJson(Map<String, dynamic> j) => Direction(
        id: j['id'] as int,
        nameUz: (j['name_uz'] ?? '') as String,
        nameRu: (j['name_ru'] ?? j['name_uz'] ?? '') as String,
        department: j['department'] as String?,
        room: '${j['room_number'] ?? ''}',
        sortOrder: (j['sort_order'] ?? 0) as int,
        issues: ((j['issues'] as List?) ?? const [])
            .map((e) => Issue.fromJson((e as Map).cast<String, dynamic>()))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      );
}

// ── Talon holati (queue_entries enum) ───────────────────────────────
enum TicketStatus { issued, called, checkedIn, inService, completed, cancelled, skipped }

TicketStatus ticketStatusFrom(String? s) {
  switch (s) {
    // `display_status` (monitor): "calling" = chaqirilmoqda, "serving" = qabulda.
    case 'called':
    case 'calling':
      return TicketStatus.called;
    case 'checked_in':
      return TicketStatus.checkedIn;
    case 'in_service':
    case 'serving':
      return TicketStatus.inService;
    case 'completed':
      return TicketStatus.completed;
    case 'cancelled':
      return TicketStatus.cancelled;
    case 'skipped':
      return TicketStatus.skipped;
    case 'issued':
    default:
      return TicketStatus.issued;
  }
}

// ── Talon (POST /kiosk/tickets + GET /kiosk/tickets/{qr}) ────────────
class Ticket {
  final String number; // ticket_number
  final String? qrToken;
  final String? qrUrl;
  final String directionName;
  final String room;
  final int position;
  final int? estimatedWaitMinutes;
  final TicketStatus status;

  const Ticket({
    required this.number,
    this.qrToken,
    this.qrUrl,
    required this.directionName,
    required this.room,
    required this.position,
    this.estimatedWaitMinutes,
    this.status = TicketStatus.issued,
  });

  Ticket copyWith({int? position, TicketStatus? status, String? room, String? directionName}) => Ticket(
        number: number,
        qrToken: qrToken,
        qrUrl: qrUrl,
        directionName: directionName ?? this.directionName,
        room: room ?? this.room,
        position: position ?? this.position,
        estimatedWaitMinutes: estimatedWaitMinutes,
        status: status ?? this.status,
      );

  /// POST /kiosk/tickets javobi (yo'nalish nomini alohida beramiz).
  factory Ticket.fromCreate(Map<String, dynamic> j, {required String directionName}) => Ticket(
        number: '${j['ticket_number'] ?? '—'}',
        qrToken: j['qr_token'] as String?,
        qrUrl: j['qr_url'] as String?,
        directionName: directionName,
        room: '${j['room_number'] ?? ''}',
        position: (j['position'] ?? 0) as int,
        estimatedWaitMinutes: j['estimated_wait_minutes'] as int?,
        status: ticketStatusFrom(j['status'] as String?),
      );

  /// GET /kiosk/tickets/{qr_token} javobi — mavjud qr_token/qr_url saqlanadi.
  Ticket withStatus(Map<String, dynamic> j) => Ticket(
        number: '${j['ticket_number'] ?? number}',
        qrToken: qrToken,
        qrUrl: qrUrl,
        directionName: '${j['direction_name'] ?? directionName}',
        room: '${j['room_number'] ?? room}',
        position: (j['position'] ?? position) as int,
        estimatedWaitMinutes: estimatedWaitMinutes,
        status: ticketStatusFrom(j['status'] as String?),
      );
}

/// Navbat holati tablosidagi boshqa navbatlar (demo).
class QueueEntry {
  final String number;
  final int position;
  final String room;
  final TicketStatus status;
  const QueueEntry({required this.number, required this.position, required this.room, required this.status});

  /// `GET /monitor/queue` javobidagi bitta band.
  /// [calling] — `calling[]` ro'yxatidan kelgan (chaqirilgan/qabulda) bo'lsa `true`.
  factory QueueEntry.fromJson(Map<String, dynamic> j, {required bool calling}) {
    // Yangi backend `display_status` beradi ("calling" | "serving"), aks holda
    // xom `status` ishlatiladi; kutayotganlar uchun — `issued`.
    final raw = (j['display_status'] ?? j['status']) as String?;
    return QueueEntry(
      number: '${j['ticket_number'] ?? ''}',
      position: (j['position'] as num?)?.toInt() ?? 0,
      room: '${j['room_number'] ?? ''}',
      status: calling ? ticketStatusFrom(raw ?? 'called') : ticketStatusFrom(raw ?? 'issued'),
    );
  }
}

// ── AI (POST /avatar/ask) ───────────────────────────────────────────
class Citation {
  final String title;
  final String url;
  final String snippet;
  const Citation({required this.title, required this.url, required this.snippet});

  factory Citation.fromJson(Map<String, dynamic> j) => Citation(
        title: '${j['title'] ?? j['name'] ?? ''}',
        url: '${j['url'] ?? ''}',
        snippet: '${j['snippet'] ?? j['text'] ?? ''}',
      );

  /// Backend `sources[]` elementi Map ham, oddiy matn (string) ham bo'lishi
  /// mumkin — ikkalasini ham xavfsiz o'qiymiz.
  factory Citation.fromAny(dynamic e) => e is Map
      ? Citation.fromJson(e.cast<String, dynamic>())
      : Citation(title: '$e', url: '', snippet: '');
}

class AiRouting {
  final bool shouldRoute;
  final int? directionId;
  final String? directionName;
  final String? reason;
  const AiRouting({this.shouldRoute = false, this.directionId, this.directionName, this.reason});

  factory AiRouting.fromJson(Map<String, dynamic>? j) => AiRouting(
        shouldRoute: (j?['should_route'] ?? false) as bool,
        directionId: j?['direction_id'] as int?,
        directionName: j?['direction_name'] as String?,
        reason: j?['reason'] as String?,
      );
}

class AiAnswer {
  final String? sessionId;
  final String answer;
  final List<Citation> citations;
  final AiRouting routing;
  final bool grounded;
  final String? disclaimer;

  const AiAnswer({
    this.sessionId,
    required this.answer,
    this.citations = const [],
    this.routing = const AiRouting(),
    this.grounded = false,
    this.disclaimer,
  });

  factory AiAnswer.fromJson(Map<String, dynamic> j) => AiAnswer(
        sessionId: j['session_id'] as String?,
        answer: '${j['answer'] ?? ''}',
        // Backend `sources[]` qaytaradi (eski shartnomada `citations` edi) —
        // ikkalasini ham qo'llab-quvvatlaymiz.
        citations: ((j['sources'] ?? j['citations']) as List? ?? const [])
            .map(Citation.fromAny)
            .toList(),
        routing: AiRouting.fromJson(j['routing'] as Map<String, dynamic>?),
        grounded: (j['grounded'] ?? false) as bool,
        disclaimer: j['disclaimer'] as String?,
      );
}

/// AI suhbat xabari. AI xabarida to'liq `answer` (citations/routing) bo'lishi mumkin.
class ChatMsg {
  final bool fromUser;
  final String text;
  final AiAnswer? answer;
  const ChatMsg({required this.fromUser, required this.text, this.answer});
}

// ── Murojaat (ADR-011 / TZ §4 — 12 status, hali API yo'q, mock) ─────

/// TZ §4.2 — murojaatning 12 holati (backend state machine kodlari izohda).
enum MurojaatStatus {
  yangi, // NEW
  biriktirilmagan, // UNASSIGNED
  biriktirildi, // ASSIGNED
  korilmoqda, // IN_REVIEW
  jarayonda, // IN_PROGRESS
  malumotKutilmoqda, // PENDING_INFO
  yonaltirildi, // FORWARDED
  bajarildi, // COMPLETED (fuqaro tasdig'i kutilmoqda)
  yopildi, // CLOSED
  qaytaOchildi, // REOPENED
  radEtildi, // REJECTED
  bekorQilindi, // CANCELLED
}

/// Murojaat ustuvorligi (TZ — normal/urgent/critical).
enum MurojaatPriority { normal, urgent, critical }

/// Backend status kodi (`NEW`, `IN_PROGRESS`…) → enum. Noma'lum kod
/// xavfsiz `yangi` ga tushadi (yangi backend qiymatida ilova yiqilmasin).
MurojaatStatus murojaatStatusFromApi(String? s) {
  switch (s?.toUpperCase()) {
    case 'UNASSIGNED':
      return MurojaatStatus.biriktirilmagan;
    case 'ASSIGNED':
      return MurojaatStatus.biriktirildi;
    case 'IN_REVIEW':
      return MurojaatStatus.korilmoqda;
    case 'IN_PROGRESS':
      return MurojaatStatus.jarayonda;
    case 'PENDING_INFO':
      return MurojaatStatus.malumotKutilmoqda;
    case 'FORWARDED':
      return MurojaatStatus.yonaltirildi;
    case 'COMPLETED':
      return MurojaatStatus.bajarildi;
    case 'CLOSED':
      return MurojaatStatus.yopildi;
    case 'REOPENED':
      return MurojaatStatus.qaytaOchildi;
    case 'REJECTED':
      return MurojaatStatus.radEtildi;
    case 'CANCELLED':
      return MurojaatStatus.bekorQilindi;
    case 'NEW':
    default:
      return MurojaatStatus.yangi;
  }
}

/// Fuqaro bekor qila oladigan holatlar (TZ §5.1 — IN_PROGRESS'da mumkin emas).
const Set<MurojaatStatus> cancellableStatuses = {
  MurojaatStatus.yangi,
  MurojaatStatus.biriktirilmagan,
  MurojaatStatus.biriktirildi,
  MurojaatStatus.korilmoqda,
  MurojaatStatus.malumotKutilmoqda,
};

/// Status tarixidagi bitta o'zgarish (TZ §5 — holat tarixi).
class StatusEvent {
  final MurojaatStatus status;
  final DateTime at;
  final Map<Lang, String>? note;
  const StatusEvent({required this.status, required this.at, this.note});
}

class Murojaat {
  final String id; // ichki id
  final String number; // XQ-2026-NNNNNN (ko'rsatiladi)
  final Map<Lang, String> title;
  final Map<Lang, String> body;
  final Map<Lang, String> category; // TZ kategoriya
  final String directionName; // tashkilot / yo'nalish
  final MurojaatPriority priority;
  final DateTime createdAt;
  final MurojaatStatus status;
  final Map<Lang, String>? response; // mas'ul rasmiy javobi (COMPLETED)
  final DateTime? deadline;
  final List<StatusEvent> history; // holat tarixi (eng eski → yangi)
  final int? rating; // 1-5 (yopilganda)
  final int reopenCount; // qayta ochish soni (TZ limit 2)
  final int confirmations; // ADR-018 — "+1 tasdiq" bergan fuqarolar soni

  const Murojaat({
    required this.id,
    required this.number,
    required this.title,
    required this.body,
    required this.category,
    required this.directionName,
    this.priority = MurojaatPriority.normal,
    required this.createdAt,
    required this.status,
    this.response,
    this.deadline,
    this.history = const [],
    this.rating,
    this.reopenCount = 0,
    this.confirmations = 0,
  });

  bool get canCancel => cancellableStatuses.contains(status);
  bool get needsInfo => status == MurojaatStatus.malumotKutilmoqda;
  bool get awaitingConfirm => status == MurojaatStatus.bajarildi;

  /// Murojaat hali ishlanmoqdami (deadline sanog'i shunda ko'rsatiladi).
  bool get isOpen =>
      status != MurojaatStatus.yopildi &&
      status != MurojaatStatus.radEtildi &&
      status != MurojaatStatus.bekorQilindi;

  /// ADR-018 — deadline'gacha qolgan vaqt. Manfiy bo'lsa muddat o'tgan.
  /// Kommunal SLA daqiqalarda bo'lgani uchun soat/daqiqa aniqligi muhim.
  Duration? get timeLeft => deadline?.difference(DateTime.now());

  /// TZ §4.2 — OVERDUE alohida holat emas, hisoblanadigan bayroq.
  bool get isOverdue =>
      deadline != null &&
      DateTime.now().isAfter(deadline!) &&
      status != MurojaatStatus.bajarildi &&
      status != MurojaatStatus.yopildi &&
      status != MurojaatStatus.radEtildi &&
      status != MurojaatStatus.bekorQilindi;

  /// Backend JSON'idan (GET /applications/mine · /{id}). Matnlar backend'dan
  /// bitta tilda keladi — uchala til kalitiga bir xil qiymat qo'yiladi.
  factory Murojaat.fromApi(Map<String, dynamic> j) {
    Map<Lang, String> l(String s) => {for (final lang in Lang.values) lang: s};
    // Backend `category`/`organization` ni **ichki obyekt** (`{id, name}`)
    // qilib qaytaradi (TZ §11); eski tekis `*_name` variantini ham qo'llaymiz.
    String nameOf(dynamic nested, dynamic flat) {
      if (nested is Map) return '${nested['name'] ?? nested['full_name'] ?? ''}';
      return '${nested ?? flat ?? ''}';
    }
    return Murojaat(
      id: '${j['id']}',
      number: '${j['number'] ?? ''}',
      title: l('${j['title'] ?? ''}'),
      body: l('${j['body'] ?? ''}'),
      category: l(nameOf(j['category'], j['category_name'])),
      directionName: nameOf(j['organization'], j['organization_name']),
      priority: MurojaatPriority.values.asNameMap()[j['priority']] ?? MurojaatPriority.normal,
      createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
      status: murojaatStatusFromApi(j['status'] as String?),
      response: j['response_text'] != null ? l('${j['response_text']}') : null,
      deadline: DateTime.tryParse('${j['deadline']}')?.toLocal(),
      history: ((j['history'] as List?) ?? [])
          .whereType<Map>()
          .map((h) => StatusEvent(
                status: murojaatStatusFromApi(h['status'] as String?),
                at: DateTime.tryParse('${h['at'] ?? h['created_at']}')?.toLocal() ?? DateTime.now(),
                note: h['note'] != null ? l('${h['note']}') : null,
              ))
          .toList(),
      rating: j['rating'] as int?,
      reopenCount: (j['reopen_count'] ?? 0) as int,
      confirmations: (j['confirmations'] ?? 0) as int,
    );
  }

  Murojaat copyWith({
    MurojaatStatus? status,
    List<StatusEvent>? history,
    int? rating,
    int? reopenCount,
    int? confirmations,
  }) =>
      Murojaat(
        id: id,
        number: number,
        title: title,
        body: body,
        category: category,
        directionName: directionName,
        priority: priority,
        createdAt: createdAt,
        status: status ?? this.status,
        response: response,
        deadline: deadline,
        history: history ?? this.history,
        rating: rating ?? this.rating,
        reopenCount: reopenCount ?? this.reopenCount,
        confirmations: confirmations ?? this.confirmations,
      );
}

/// `POST /avatar/voice-token` javobi — Gemini Live'ga to'g'ridan-to'g'ri
/// ulanish uchun qisqa muddatli (≈30 daq, 1 martalik) token va sessiya sozlamalari.
///
/// `modality` serverdan boshqariladi (ADR: `GEMINI_LIVE_MODALITY`):
///   • `AUDIO` — Gemini o'z ovozida gapiradi (ilova shuni kutadi);
///   • `TEXT`  — Gemini matn qaytaradi, ovozni backend TTS (`muxlisa`) beradi.
/// Ilova `modality`ga qarab ishlaydi — server tomondan almashtirilsa kod o'zgarmaydi.
class VoiceToken {
  final String token;
  final DateTime? expireTime;
  final String model;
  final String voice;
  final String language;
  final String modality;
  final String tts;

  const VoiceToken({
    required this.token,
    required this.model,
    this.expireTime,
    this.voice = 'Aoede',
    this.language = 'auto',
    this.modality = 'AUDIO',
    this.tts = '',
  });

  /// Gemini o'z ovozi bilan gapiradimi.
  bool get isAudio => modality.toUpperCase() == 'AUDIO';

  /// `speechConfig` uchun yaroqli ovoz nomi. Backend `voice: "auto"` (yoki bo'sh)
  /// yuborsa Gemini `1007 — No matching speaker voice` bilan ulanishni yopadi;
  /// shu holatда haqiqiy ovozga tushamiz (himoya — token ovozni qulflamagan bo'lsa).
  String get effectiveVoice {
    final v = voice.trim();
    if (v.isEmpty || v.toLowerCase() == 'auto') return 'Aoede';
    return v;
  }

  /// `language: "auto"` — Gemini tilni o'zi aniqlaydi, `languageCode` yuborilmaydi.
  String? get languageCode {
    final l = language.trim();
    if (l.isEmpty || l.toLowerCase() == 'auto') return null;
    return l;
  }

  bool get isExpired =>
      expireTime != null && DateTime.now().toUtc().isAfter(expireTime!);

  factory VoiceToken.fromJson(Map<String, dynamic> j) => VoiceToken(
        token: '${j['token'] ?? ''}',
        expireTime: DateTime.tryParse('${j['expire_time'] ?? ''}')?.toUtc(),
        model: '${j['model'] ?? 'models/gemini-3.1-flash-live-preview'}',
        voice: '${j['voice'] ?? 'Aoede'}',
        language: '${j['language'] ?? 'auto'}',
        modality: '${j['modality'] ?? 'AUDIO'}',
        tts: '${j['tts'] ?? ''}',
      );
}
