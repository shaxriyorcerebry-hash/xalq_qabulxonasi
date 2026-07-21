import 'package:screen_brightness/screen_brightness.dart';

/// ADR-020 — QR ko'rsatilganda ekran yorqinligini maksimalga ko'taradi
/// (eshik kioski skaneri o'qishi uchun), chiqishda avvalgi holatga qaytaradi.
///
/// Har chaqiruv try/catch ichida — plugin ishlamaydigan muhitda (web,
/// ba'zi emulyatorlar) ilova yiqilmasligi kerak.
class QrBrightness {
  QrBrightness._();

  static bool _boosted = false;

  static Future<void> boost() async {
    if (_boosted) return;
    _boosted = true;
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
    } catch (_) {}
  }

  static Future<void> restore() async {
    if (!_boosted) return;
    _boosted = false;
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (_) {}
  }
}
