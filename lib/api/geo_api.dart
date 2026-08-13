import '../core/l10n.dart';
import 'api_client.dart';

/// Hududiy birlik (viloyat yoki tuman) — backend `id` + 3 tilli nom.
///
/// `id` — register'da `region_id`/`district_id` sifatida yuboriladi (int).
/// Nom `name_uz`/`name_ru`/`name_en` (yoki oddiy `name`) dan yig'iladi.
class GeoPlace {
  final int id;
  final Map<Lang, String> name;

  const GeoPlace({required this.id, required this.name});

  String label(Lang lang) => name[lang] ?? name[Lang.uz] ?? name.values.first;

  factory GeoPlace.fromJson(Map<String, dynamic> j) {
    final uz = (j['name_uz'] ?? j['name'] ?? '').toString();
    final ru = (j['name_ru'] ?? uz).toString();
    final en = (j['name_en'] ?? uz).toString();
    return GeoPlace(
      id: (j['id'] as num).toInt(),
      name: {Lang.uz: uz, Lang.ru: ru, Lang.en: en},
    );
  }

  /// Qurilmadagi kesh uchun (`ProfileStore`) — `fromJson` bilan teskari.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name_uz': name[Lang.uz],
        'name_ru': name[Lang.ru],
        'name_en': name[Lang.en],
      };

  @override
  bool operator ==(Object other) => other is GeoPlace && other.id == id;

  @override
  int get hashCode => id;
}

/// Public geo API — register'dan **oldin** (auth talab qilmaydi) yashash
/// hududini tanlash uchun.
///
/// Backend (2026-07-26): `GET /geo/regions`, `GET /geo/districts?region_id=`.
/// Javob ro'yxati to'g'ridan-to'g'ri list, yoki `{items|regions|districts:[…]}`
/// ko'rinishida bo'lishi mumkin — ikkalasi ham qo'llab-quvvatlanadi.
class GeoApi {
  final _client = ApiClient.instance;

  /// `GET /geo/regions` — viloyatlar (hozircha 1 ta: Toshkent viloyati).
  Future<List<GeoPlace>> regions() async {
    final res = await _client.dio.get('/geo/regions');
    if (res.statusCode != 200) {
      throw ApiException('geo_regions_failed', statusCode: res.statusCode);
    }
    return _parseList(res.data, keys: const ['regions', 'items']);
  }

  /// `GET /geo/districts?region_id=` — tanlangan viloyatning tumanlari/shaharlari.
  Future<List<GeoPlace>> districts(int regionId) async {
    final res = await _client.dio.get('/geo/districts', queryParameters: {'region_id': regionId});
    if (res.statusCode != 200) {
      throw ApiException('geo_districts_failed', statusCode: res.statusCode);
    }
    return _parseList(res.data, keys: const ['districts', 'items']);
  }

  List<GeoPlace> _parseList(dynamic data, {required List<String> keys}) {
    List raw;
    if (data is List) {
      raw = data;
    } else if (data is Map) {
      raw = keys.map((k) => data[k]).firstWhere((v) => v is List, orElse: () => const []) as List;
    } else {
      raw = const [];
    }
    return raw
        .whereType<Map>()
        .map((e) => GeoPlace.fromJson(e.cast<String, dynamic>()))
        .toList();
  }
}
