/// JSON'dan **himoyalangan** o'qish yordamchilari.
///
/// Backend maydonni turli ko'rinishda yuborishi mumkin (`1`/`0` bool o'rniga,
/// `3.0`/`12.5` int o'rniga, `"3"` matn). To'g'ridan-to'g'ri `as int`/`as bool`
/// cast bunday holatda `type '…' is not a subtype of …` xatosi bilan **butun
/// parsing'ni yiqitadi** — bitta ekran o'rniga ilova qismi ishlamay qoladi.
/// Shu funksiyalar hech qachon xato otmaydi, faqat fallback qaytaradi.
library;

/// Xavfsiz int: int, double (`3.0`→3, `12.5`→12), matn (`"3"`), yoki `null`.
int? asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}');
}

/// Xavfsiz bool: bool, `1`/`0` (num), `"true"`/`"1"`/`"yes"` (matn).
bool asBool(dynamic v, {bool fallback = false}) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = '${v ?? ''}'.trim().toLowerCase();
  if (s == 'true' || s == '1' || s == 'yes') return true;
  if (s == 'false' || s == '0' || s == 'no') return false;
  return fallback;
}
