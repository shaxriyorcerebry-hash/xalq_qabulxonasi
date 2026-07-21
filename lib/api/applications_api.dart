import '../data/app_data.dart';
import '../models/models.dart';
import 'api_client.dart';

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
        applicationId: (j['id'] ?? j['application_id']) as int,
        number: '${j['number'] ?? ''}',
        title: '${j['title'] ?? ''}',
        confirmations: (j['confirmations'] ?? 0) as int,
        alreadyConfirmed: (j['already_confirmed'] ?? false) as bool,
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

  /// ADR-018 — yangi murojaat yuborishdan oldin shu mahalla+kategoriya
  /// bo'yicha ochiq murojaat bor-yo'qligini tekshiradi.
  /// `null` → dublikat yo'q, oddiy yuborish davom etadi.
  Future<DuplicateHit?> checkDuplicate({
    required String categoryId,
    String? mahalla,
    required String district,
  }) async {
    if (!_live) return null; // demo — dedup tekshiruvi o'tkazib yuboriladi

    try {
      final res = await _client.dio.get('/applications/check-duplicate', queryParameters: {
        // Jonli kategoriya `id` int; statik demo id ('utilities') bo'lsa xom holicha.
        'category_id': int.tryParse(categoryId) ?? categoryId,
        'district': district,
        'mahalla': ?mahalla,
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
  Future<String> submit({
    required String categoryId,
    required String region,
    required String district,
    String? mahalla,
    required String title,
    required String body,
    required String priority, // normal | urgent | critical
    List<String> attachments = const [],
    String? aiSolution,
    required String apiLang,
  }) async {
    if (_live) {
      final res = await _client.dio.post('/applications', data: {
        'category_id': int.tryParse(categoryId) ?? categoryId,
        'region': region,
        'district': district,
        'mahalla': mahalla,
        'title': title,
        'body': body,
        'priority': priority,
        'attachments': attachments,
        'ai_solution': aiSolution,
        'language': apiLang,
        'source': source, // ADR-019 — online → tuman darajasi
      });
      return '${(res.data as Map)['number']}';
    }

    // Demo — tarmoqqa chiqmasdan raqam generatsiya qilinadi.
    await Future.delayed(const Duration(milliseconds: 700));
    final seq = DateTime.now().millisecondsSinceEpoch % 1000000;
    return 'XQ-2026-${seq.toString().padLeft(6, '0')}';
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

  /// `POST /applications/{id}/info` — `PENDING_INFO` javobi (TZ §11.6).
  /// Backend maydoni — `body`.
  Future<bool> provideInfo(String id, {required String text}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    }
    final res = await _client.dio.post('/applications/$id/info', data: {'body': text});
    return res.statusCode == 200 || res.statusCode == 201;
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

  // TODO(base URL kelgach): kategoriya + hudud ro'yxatini API'dan olish —
  // javob kontrakti (icon/sla_minutes maydonlari) aniqlangach demo
  // `AppData.categories/regions` o'rniga ulanadi.
}
