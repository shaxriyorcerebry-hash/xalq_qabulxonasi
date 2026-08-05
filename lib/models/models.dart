import '../core/json_x.dart';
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
        id: asInt(j['id']) ?? 0,
        nameUz: '${j['name_uz'] ?? ''}',
        nameRu: '${j['name_ru'] ?? j['name_uz'] ?? ''}',
        roomNumber: j['room_number']?.toString(),
        ticketPrefix: j['ticket_prefix'] as String?,
        sortOrder: asInt(j['sort_order']) ?? 0,
        receptionTarget: j['reception_target'] as String?,
      );

  /// **Onlayn ariza** uchun tanlanadigan manzillar.
  ///
  /// **Prezident Xalq qabulxonasiga ariza yuborilmaydi** (2026-07-30 qarori) —
  /// onlayn murojaat faqat **hokim qabuliga** ketadi. Server ro'yxatida manzil
  /// qolaverishi mumkin, filtr ilova tomonida.
  ///
  /// ⚠️ **Navbat olishga taalluqli emas:** u yerda Prezident Xalq qabulxonasi
  /// ham ko'rinadi va navbat **doim** olinadi (vaqt cheklovi shaxsiy qabul
  /// jadvalidagi yozuvga qarab qo'llanadi — `ReceptionWindow`).
  ///
  /// ⚠️ Ilgari yuborilgan murojaat tafsilotida `reception_target: prezident`
  /// baribir ko'rsatiladi (fuqaro o'z tarixini to'liq ko'rishi kerak).
  ///
  /// Agar filtrdan **hech narsa qolmasa** (masalan backend nomlashni butunlay
  /// o'zgartirsa) — asl ro'yxat qaytariladi: bo'sh tanlov ekranni umuman
  /// ishlamaydigan qilib qo'yadi, bu esa yomonroq.
  static List<ReceptionPoint> selectable(List<ReceptionPoint> all) {
    final kept = all.where((p) => p.target != 'prezident').toList();
    return kept.isEmpty ? all : kept;
  }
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
        id: asInt(j['id']) ?? 0,
        nameUz: '${j['name_uz'] ?? ''}',
        nameRu: '${j['name_ru'] ?? j['name_uz'] ?? ''}',
        sortOrder: asInt(j['sort_order']) ?? 0,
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
        id: asInt(j['id']) ?? 0,
        nameUz: '${j['name_uz'] ?? ''}',
        nameRu: '${j['name_ru'] ?? j['name_uz'] ?? ''}',
        department: j['department'] as String?,
        room: '${j['room_number'] ?? ''}',
        sortOrder: asInt(j['sort_order']) ?? 0,
        issues: ((j['issues'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Issue.fromJson(e.cast<String, dynamic>()))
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
        position: asInt(j['position']) ?? 0,
        estimatedWaitMinutes: asInt(j['estimated_wait_minutes']),
        status: ticketStatusFrom(j['status'] as String?),
      );

  /// GET /kiosk/tickets/{qr_token} javobi — mavjud qr_token/qr_url saqlanadi.
  Ticket withStatus(Map<String, dynamic> j) => Ticket(
        number: '${j['ticket_number'] ?? number}',
        qrToken: qrToken,
        qrUrl: qrUrl,
        directionName: '${j['direction_name'] ?? directionName}',
        room: '${j['room_number'] ?? room}',
        position: asInt(j['position']) ?? position,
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
        shouldRoute: asBool(j?['should_route']),
        directionId: asInt(j?['direction_id']),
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
        routing: AiRouting.fromJson(
            j['routing'] is Map ? (j['routing'] as Map).cast<String, dynamic>() : null),
        grounded: asBool(j['grounded']),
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

  /// `GET /applications/{id}/history` bandidan (fuqaro-tomon timeline,
  /// 2026-08-04). `FORWARDED` bandида `organization: {id, name}` bo'ladi —
  /// nomi izohga yoziladi («Elektr tarmoqlari»).
  factory StatusEvent.fromApi(Map<String, dynamic> j) {
    final org = j['organization'];
    final orgName = org is Map ? '${org['name'] ?? ''}' : '';
    return StatusEvent(
      status: murojaatStatusFromApi(j['status'] as String?),
      at: DateTime.tryParse('${j['at'] ?? j['created_at']}')?.toLocal() ?? DateTime.now(),
      note: orgName.isEmpty ? null : {for (final l in Lang.values) l: orgName},
    );
  }
}

/// Kioskda olingan navbat taloni — `queue_ticket` (`/applications/mine`,
/// `/{id}`, 2026-08-04). Fuqaro chekni jismonan kioskda oladi, ilova faqat
/// **kuzatadi**.
class MurojaatTicket {
  final String number; // ticket_number (H-004)
  final String room; // room_number (102)
  final TicketStatus status;

  const MurojaatTicket({required this.number, required this.room, required this.status});

  factory MurojaatTicket.fromJson(Map<String, dynamic> j) => MurojaatTicket(
        number: '${j['ticket_number'] ?? ''}',
        room: '${j['room_number'] ?? ''}',
        status: ticketStatusFrom(j['status'] as String?),
      );
}

/// Murojaatga biriktirilgan fayl — ilovada **faqat ko'rsatiladi**,
/// yuborilgandan keyin o'zgartirib yoki o'chirib bo'lmaydi.
class MurojaatAttachment {
  final String url;
  final String name;

  const MurojaatAttachment({required this.url, this.name = ''});

  /// Rasm ekanini kengaytmadan aniqlaymiz — shunda ko'rib chiqish uchun
  /// eskiz (thumbnail) ko'rsatiladi, boshqa turlar uchun fayl ikonkasi.
  bool get isImage {
    final u = url.toLowerCase();
    return u.endsWith('.jpg') || u.endsWith('.jpeg') || u.endsWith('.png') || u.endsWith('.webp');
  }

  factory MurojaatAttachment.fromJson(Map<String, dynamic> j) {
    // Backend maydon nomi hali qat'iy emas — ehtimoliy variantlar o'qiladi.
    final url = '${j['url'] ?? j['file_url'] ?? j['path'] ?? j['file'] ?? ''}';
    return MurojaatAttachment(
      url: url,
      name: '${j['name'] ?? j['filename'] ?? j['original_name'] ?? ''}',
    );
  }
}

/// `int` yoki raqamli satrni `int?` ga aylantiradi.
// Xavfsiz JSON o'qish (`asInt`/`asBool`) — `core/json_x.dart`.

/// Bitta satrni uchala tilga qo'yadi (backend bir tilda bergan holat).
Map<Lang, String> _localized(String s) =>
    s.isEmpty ? const {} : {for (final l in Lang.values) l: s};

/// `{id, name, name_uz, name_ru}` obyektidan ko'p tilli nom yig'adi.
///
/// `null` (masalan «Boshqa masala» → `issue: null`) yoki nomsiz obyekt
/// uchun bo'sh map qaytadi — ekran bunday qatorni umuman chizmaydi.
/// Tarjima bo'lmasa o'zbekchaga tushadi.
Map<Lang, String> _localizedName(dynamic v) {
  if (v is! Map) return const {};
  final uz = '${v['name_uz'] ?? v['name'] ?? ''}';
  if (uz.isEmpty) return const {};
  String pick(String key) {
    final s = v[key];
    return (s == null || '$s'.isEmpty) ? uz : '$s';
  }

  return {
    Lang.uz: uz,
    Lang.ru: pick('name_ru'),
    Lang.en: pick('name_en'),
  };
}

class Murojaat {
  final String id; // ichki id
  final String number; // XQ-2026-NNNNNN (ko'rsatiladi)
  final Map<Lang, String> title;
  final Map<Lang, String> body;
  final Map<Lang, String> category; // TZ kategoriya

  /// Yo'nalish — backend `{id, name, name_uz, name_ru}` obyekti sifatida
  /// qaytaradi (2026-07-28 dan), shuning uchun ko'p tilli saqlanadi.
  final Map<Lang, String> direction;

  /// Murojaat kimga yuborilgan — `prezident` | `hokim`
  /// (`POST /applications` dagi `reception_target`).
  final String? receptionTarget;

  /// Yo'nalish ichidagi aniq masala. «Boshqa masala» tanlansa server
  /// `issue: null` qaytaradi — bunda bo'sh qoladi.
  final Map<Lang, String> issue;

  /// Server nom o'rniga faqat **id** bergan holat uchun. Nomni ilova
  /// `/kiosk/directions` ma'lumotnomasidan (tokensiz) topib oladi.
  final int? directionId;
  final int? issueId;

  /// Biriktirilgan fayllar — **faqat ko'rish** uchun (o'zgartirib bo'lmaydi).
  final List<MurojaatAttachment> attachments;

  final MurojaatPriority priority;
  final DateTime createdAt;
  final MurojaatStatus status;
  final Map<Lang, String>? response; // mas'ul rasmiy javobi (COMPLETED)
  final DateTime? deadline;
  final List<StatusEvent> history; // holat tarixi (eng eski → yangi)
  final int? rating; // 1-5 (yopilganda)
  final int reopenCount; // qayta ochish soni (TZ limit 2)
  final int confirmations; // ADR-018 — "+1 tasdiq" bergan fuqarolar soni

  /// Backend `awaiting_confirmation` (2026-08-04) — fuqaro Ha/Yo'q ni
  /// ko'rsatish tetigi. `true`: tashkilot COMPLETED yubordi YOKI deadline o'tdi.
  /// `null` bo'lsa (eski javob) — statusdan hisoblanadi.
  final bool? awaitingConfirmApi;

  /// `completed` | `deadline` | `null` — Ha/Yo'q oynasi tepasidagi matn uchun.
  final String? resolutionReason;

  /// Kioskda olingan navbat taloni (bo'lsa) — ilovada faqat kuzatiladi.
  final MurojaatTicket? queueTicket;

  const Murojaat({
    required this.id,
    required this.number,
    required this.title,
    required this.body,
    required this.category,
    this.direction = const {},
    this.receptionTarget,
    this.issue = const {},
    this.directionId,
    this.issueId,
    this.attachments = const [],
    this.priority = MurojaatPriority.normal,
    required this.createdAt,
    required this.status,
    this.response,
    this.deadline,
    this.history = const [],
    this.rating,
    this.reopenCount = 0,
    this.confirmations = 0,
    this.awaitingConfirmApi,
    this.resolutionReason,
    this.queueTicket,
  });

  bool get canCancel => cancellableStatuses.contains(status);

  /// Fuqaro «hal etildimi» (Ha/Yo'q) ni ko'radimi. Backend `awaiting_confirmation`
  /// bergan bo'lsa — o'shani ishlatamiz (deadline holati ham qamraladi); aks
  /// holda eski mantiq (COMPLETED statusi).
  bool get awaitingConfirm => awaitingConfirmApi ?? (status == MurojaatStatus.bajarildi);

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
      // Yo'nalish/masala — 2026-07-28 dan `{id, name, name_uz, name_ru}`
      // obyekti. Eski `organization` shakli ham qo'llab-quvvatlanadi.
      direction: _localizedName(j['direction']).isEmpty
          ? _localized(nameOf(j['organization'], j['organization_name'] ?? j['direction_name']))
          : _localizedName(j['direction']),
      issue: _localizedName(j['issue']),
      // Nom kelmasa ham id qoladi — ekran uni ma'lumotnomadan tarjima qiladi.
      directionId: asInt(j['direction_id'] ?? (j['direction'] is Map ? j['direction']['id'] : null)),
      issueId: asInt(j['issue_id'] ?? (j['issue'] is Map ? j['issue']['id'] : null)),
      receptionTarget: j['reception_target'] as String?,
      attachments: ((j['attachments'] as List?) ?? const [])
          .whereType<Map>()
          .map((a) => MurojaatAttachment.fromJson(a.cast<String, dynamic>()))
          .toList(),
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
      rating: asInt(j['rating']),
      reopenCount: asInt(j['reopen_count']) ?? 0,
      confirmations: asInt(j['confirmations']) ?? 0,
      awaitingConfirmApi: j['awaiting_confirmation'] is bool ? j['awaiting_confirmation'] as bool : null,
      resolutionReason: j['resolution_reason'] as String?,
      queueTicket: j['queue_ticket'] is Map
          ? MurojaatTicket.fromJson((j['queue_ticket'] as Map).cast<String, dynamic>())
          : null,
    );
  }

  Murojaat copyWith({
    MurojaatStatus? status,
    List<StatusEvent>? history,
    int? rating,
    int? reopenCount,
    int? confirmations,
    int? directionId,
    int? issueId,
    String? receptionTarget,
    bool? awaitingConfirmApi,
    String? resolutionReason,
    MurojaatTicket? queueTicket,
  }) =>
      Murojaat(
        id: id,
        number: number,
        title: title,
        body: body,
        category: category,
        direction: direction,
        receptionTarget: receptionTarget ?? this.receptionTarget,
        issue: issue,
        directionId: directionId ?? this.directionId,
        issueId: issueId ?? this.issueId,
        attachments: attachments,
        priority: priority,
        createdAt: createdAt,
        status: status ?? this.status,
        response: response,
        deadline: deadline,
        history: history ?? this.history,
        rating: rating ?? this.rating,
        reopenCount: reopenCount ?? this.reopenCount,
        confirmations: confirmations ?? this.confirmations,
        awaitingConfirmApi: awaitingConfirmApi ?? this.awaitingConfirmApi,
        resolutionReason: resolutionReason ?? this.resolutionReason,
        queueTicket: queueTicket ?? this.queueTicket,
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
