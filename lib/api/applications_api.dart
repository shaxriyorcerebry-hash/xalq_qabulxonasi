import 'package:dio/dio.dart';

import '../core/json_x.dart';
import '../data/app_data.dart';
import '../models/models.dart';
import 'api_client.dart';

/// Murojaat yaratilgandan keyingi natija — `id` fayl biriktirish uchun kerak.
class SubmitResult {
  final int? id;
  final String number; // XQ-2026-NNNNNN
  const SubmitResult({required this.id, required this.number});
}

/// Fuqaro murojaati bo'yicha topilgan dublikat (ADR-018 dedup).
class DuplicateHit {
  final int applicationId;
  final String number; // XQ-2026-NNNNNN
  final String title;
  final int confirmations;
  final bool alreadyConfirmed; // shu fuqaro allaqachon tasdiqlaganmi

  const DuplicateHit({
    required this.applicationId,
    required this.number,
    required this.title,
    this.confirmations = 0,
    this.alreadyConfirmed = false,
  });

  factory DuplicateHit.fromJson(Map<String, dynamic> j) => DuplicateHit(
        applicationId: asInt(j['id'] ?? j['application_id']) ?? 0,
        number: '${j['number'] ?? ''}',
        title: '${j['title'] ?? ''}',
        confirmations: asInt(j['confirmations']) ?? 0,
        alreadyConfirmed: asBool(j['already_confirmed']),
      );
}

/// Murojaat (ariza) API — TZ §10/§11 + ADR-018 (dedup) + ADR-019 (kanal).
///
/// ✅ BACKEND: endpointlar `qabulxona.gennis.uz` ga **deploy qilingan**
/// (2026-07-21 tekshiruvi: `/applications/*` → `401`, ya'ni jonli). Shu sabab
/// `_live = true` — barcha metodlar haqiqiy API bilan ishlaydi. Demo javoblar
/// faqat `_live=false` (offline sinov) uchun qoldirilgan.
class ApplicationsApi {
  final _client = ApiClient.instance;

  /// Jonli backend. Offline demo uchun `false` qilinadi.
  static const bool _live = true;

  /// ADR-019 — kanal murojaat qaysi darajaga tushishini belgilaydi.
  /// `mobile` → tuman/shahar · `kiosk` → viloyat. Ilova doim `mobile` yuboradi.
  static const String source = 'mobile';

  /// ADR-018 — yangi murojaat yuborishdan oldin shu yo'nalish bo'yicha ochiq
  /// murojaat bor-yo'qligini tekshiradi. Hudud serverда fuqaro profilidan
  /// olinadi. `null` → dublikat yo'q, oddiy yuborish davom etadi.
  Future<DuplicateHit?> checkDuplicate({required int directionId}) async {
    if (!_live) return null; // demo — dedup tekshiruvi o'tkazib yuboriladi

    try {
      final res = await _client.dio.get('/applications/check-duplicate', queryParameters: {
        'direction_id': directionId,
      });
      final data = res.data;
      if (res.statusCode == 200 && data is Map && data['id'] != null) {
        return DuplicateHit.fromJson(data.cast<String, dynamic>());
      }
      return null;
    } catch (_) {
      // Dedup ixtiyoriy qadam — xato bo'lsa fuqaroni to'xtatmaymiz.
      return null;
    }
  }

  /// ADR-018 — mavjud murojaatga "+1 tasdiq" qo'shadi (yangi yaratilmaydi).
  /// Bir fuqaro bir marta (backend UNIQUE) — takror bo'lsa `false`.
  Future<bool> confirm(int applicationId) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 400));
      return true;
    }
    try {
      final res = await _client.dio.post('/applications/$applicationId/confirm');
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Murojaat yuboradi va murojaat raqamini (`XQ-2026-NNNNNN`) qaytaradi.
  ///
  /// Shartnoma (2026-07-26): `{direction_id?, issue_id?, reception_target,
  /// title, body, source:"mobile"}`. **Hudud yuborilmaydi** — backend uni
  /// fuqaro profilidan (register'da tanlangan tuman) oladi va o'sha tuman
  /// hokimi/mas'uliga yo'naltiradi.
  ///
  /// [directionId] va [issueId] **ixtiyoriy** (backend 2026-07-30 dan `null`
  /// qabul qiladi): onlayn ariza formasida yo'nalish/masala tanlanmaydi —
  /// murojaatni mas'ul xodim o'zi tasniflaydi. ⚠️ Navbat oqimida
  /// (`POST /kiosk/tickets`) ular hamon **majburiy** — u yerga tegilmagan.
  Future<SubmitResult> submit({
    int? directionId,
    int? issueId,
    required String receptionTarget, // hokim | prezident
    required String title,
    required String body,
    required String priority, // normal | urgent | critical
    List<String> attachments = const [],
    String? aiSolution,
    required String apiLang,
  }) async {
    if (_live) {
      final res = await _client.dio.post('/applications', data: {
        'direction_id': ?directionId,
        'issue_id': ?issueId,
        'reception_target': receptionTarget,
        'title': title,
        'body': body,
        'priority': priority,
        if (attachments.isNotEmpty) 'attachments': attachments,
        'ai_solution': ?aiSolution,
        'language': apiLang,
        'source': source, // ADR-019 — online → tuman darajasi
      });
      final data = res.data;
      if ((res.statusCode == 200 || res.statusCode == 201) && data is Map && data['number'] != null) {
        return SubmitResult(
          id: (data['id'] as num?)?.toInt(),
          number: '${data['number']}',
        );
      }
      throw ApiException('${res.data}', statusCode: res.statusCode);
    }

    // Demo — tarmoqqa chiqmasdan raqam generatsiya qilinadi.
    await Future.delayed(const Duration(milliseconds: 700));
    final seq = DateTime.now().millisecondsSinceEpoch % 1000000;
    return SubmitResult(id: null, number: 'XQ-2026-${seq.toString().padLeft(6, '0')}');
  }

  /// `POST /applications/{id}/attachments` — foto/hujjat biriktirish
  /// (multipart, maks **10 MB**, MIME: rasm/pdf). Izoh majburiy emas.
  ///
  /// Bitta fayl yuklanmasa ham murojaat allaqachon yaratilgan bo'ladi —
  /// shuning uchun xato yutiladi va `false` qaytadi (fuqaro to'xtatilmaydi).
  Future<bool> uploadAttachment(int applicationId, String filePath) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 300));
      return true;
    }
    try {
      final name = filePath.split(RegExp(r'[/\\]')).last;
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: name),
      });
      final res = await _client.dio.post('/applications/$applicationId/attachments', data: form);
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  // ── Murojaat hayot sikli (base URL kelgach `_live=true` bilan jonli) ──

  /// `GET /applications/mine` — mening murojaatlarim.
  Future<List<Murojaat>> fetchMine() async {
    if (!_live) return AppData.demoMurojaatlar();
    final res = await _client.dio.get('/applications/mine');
    if (res.statusCode != 200) throw ApiException('${res.data}', statusCode: res.statusCode);
    final list = res.data is List ? res.data as List : (res.data as Map)['items'] as List? ?? [];
    return list.whereType<Map>().map((j) => Murojaat.fromApi(j.cast<String, dynamic>())).toList();
  }

  /// `GET /applications/{id}` — tafsilot (tarix, javob, ilovalar).
  Future<Murojaat?> fetchDetail(String id) async {
    if (!_live) return null; // demo rejimda ro'yxatdagi obyekt ishlatiladi
    final res = await _client.dio.get('/applications/$id');
    if (res.statusCode != 200) return null;
    return Murojaat.fromApi((res.data as Map).cast<String, dynamic>());
  }

  /// `GET /applications/{id}/history` — **fuqaro-tomon** timeline (2026-08-04):
  /// `[{status, at, actor_type}]`, `FORWARDED` bandида `organization`.
  /// Hokimga eskalatsiya bu ro'yxatда **yo'q** (ichki jarayon).
  ///
  /// Xato bo'lsa bo'sh ro'yxat — ekran mavjud (embedded) tarixni ishlatadi.
  Future<List<StatusEvent>> fetchHistory(String id) async {
    if (!_live) return const [];
    try {
      final res = await _client.dio.get('/applications/$id/history');
      if (res.statusCode != 200) return const [];
      final data = res.data;
      final list = data is List ? data : (data is Map ? data['items'] as List? ?? const [] : const []);
      return list
          .whereType<Map>()
          .map((h) => StatusEvent.fromApi(h.cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// `POST /applications/{id}/cancel` — fuqaro o'zi bekor qiladi (TZ §5.1).
  Future<bool> cancel(String id, {String? reason}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    }
    final res = await _client.dio.post('/applications/$id/cancel', data: {'reason': ?reason});
    return res.statusCode == 200;
  }

  /// `POST /applications/{id}/confirm-close` — "Hal etildi" + **1-5 baho majburiy**.
  Future<bool> confirmClose(String id, {required int rating, String? comment}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    }
    final res = await _client.dio.post('/applications/$id/confirm-close', data: {
      'rating': rating,
      'comment': ?comment,
    });
    return res.statusCode == 200;
  }

  /// `POST /applications/{id}/reopen` — "Hal etilmadi", **izoh majburiy**.
  /// Backend maks 2 marta ruxsat beradi — 3-chisida 403/409 qaytadi.
  Future<bool> reopen(String id, {required String comment}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    }
    final res = await _client.dio.post('/applications/$id/reopen', data: {'comment': comment});
    return res.statusCode == 200;
  }

  /// `GET /applications/track/{number}` — **ro'yxatdan o'tmasdan** murojaat
  /// holatini bilish (TZ §10). Token talab qilinmaydi va javobda shaxsiy
  /// ma'lumot bo'lmaydi — faqat raqam, holat, sana.
  ///
  /// Topilmasa `null` qaytaradi (`404`), tarmoq/server xatosida
  /// [ApiException] otadi — ekran ikkalasini boshqacha ko'rsatadi.
  Future<TrackResult?> track(String number) async {
    try {
      final res = await _client.dio.get('/applications/track/$number');
      if (res.statusCode == 404) return null;
      if (res.statusCode != 200 || res.data is! Map) {
        throw ApiException('${res.data}', statusCode: res.statusCode);
      }
      return TrackResult.fromJson((res.data as Map).cast<String, dynamic>());
    } catch (e) {
      final api = _client.toApiException(e);
      if (api.isNotFound) return null;
      throw api;
    }
  }

  // TODO(base URL kelgach): kategoriya + hudud ro'yxatini API'dan olish —
  // javob kontrakti (icon/sla_minutes maydonlari) aniqlangach demo
  // `AppData.categories/regions` o'rniga ulanadi.
}

/// `GET /applications/track/{number}` javobi — ommaviy (tokensiz) qidiruv.
///
/// Server faqat shu maydonlarni qaytaradi: to'liq murojaat obyekti emas,
/// shuning uchun [Murojaat] o'rniga alohida yengil model.
class TrackResult {
  final String number;
  final MurojaatStatus status;
  final MurojaatPriority priority;
  final String title;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime? closedAt;

  /// Javobda yo'nalish **id** ko'rinishida keladi — nom `/kiosk/directions`
  /// ma'lumotnomasidan olinadi (`DirectoryStore`).
  final int? directionId;

  /// `prezident` | `hokim`.
  final String? receptionTarget;

  const TrackResult({
    required this.number,
    required this.status,
    required this.priority,
    required this.title,
    required this.createdAt,
    this.completedAt,
    this.closedAt,
    this.directionId,
    this.receptionTarget,
  });

  factory TrackResult.fromJson(Map<String, dynamic> j) {
    DateTime? date(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
    return TrackResult(
      number: '${j['number'] ?? ''}',
      status: murojaatStatusFromApi(j['status'] as String?),
      // `Murojaat.fromApi` bilan bir xil usul — nomlar enum bilan mos.
      priority: MurojaatPriority.values.asNameMap()['${j['priority']}'] ?? MurojaatPriority.normal,
      title: '${j['title'] ?? ''}',
      createdAt: date(j['created_at']) ?? DateTime.now(),
      completedAt: date(j['completed_at']),
      closedAt: date(j['closed_at']),
      directionId: asInt(j['direction_id']),
      receptionTarget: j['reception_target'] as String?,
    );
  }
}
