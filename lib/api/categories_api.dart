import 'api_client.dart';
import '../data/app_data.dart';

/// Kategoriyalar API — `GET /categories` (public).
///
/// Backend qaytaradi: `[{id:int, name:str, sla_minutes:int, icon:str?, color:str?}]`.
/// ⚠️ `id` — **int** (masalan `3`), ariza yuborishda `category_id` shu qiymat bilan
/// ketishi kerak; ilovaning eski statik ro'yxatida `id` matn ('utilities') edi.
class CategoriesApi {
  final _client = ApiClient.instance;

  /// Jonli kategoriyalar; xato/bo'sh bo'lsa statik ro'yxatga (`AppData.categories`)
  /// tushadi — ariza ekrani hech qachon bo'sh dropdown ko'rsatmasin.
  Future<List<AppCategory>> fetch(String apiLang) async {
    try {
      final res = await _client.dio.get(
        '/categories',
        queryParameters: {'lang': apiLang},
      );
      if (res.statusCode == 200 && res.data is List) {
        final list = (res.data as List)
            .whereType<Map>()
            .map((e) => AppCategory.fromApi(e.cast<String, dynamic>()))
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {
      // Tarmoq yo'q / endpoint yo'q — statik ro'yxat bilan davom etamiz.
    }
    return AppData.categories;
  }
}
