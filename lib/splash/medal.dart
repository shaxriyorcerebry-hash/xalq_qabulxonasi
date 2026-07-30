import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'painters/arc_text_painter.dart';
import 'painters/coin_ring_painter.dart';
import 'painters/flag_ribbon_painter.dart';

/// «XALQ QABULXONASI» gerbli medali — ilovaning **yagona logotipi**.
///
/// Barcha bo'lak progresslari sukut bo'yicha `1.0` — ya'ni oddiy holatda
/// **to'liq yig'ilgan logotip** chiziladi va uni istalgan ekranda ishlatsa
/// bo'ladi (login, drawer, sarlavha). Splash animatsiyasi esa aynan shu
/// qiymatlarni bosqichma-bosqich oshirib, logotipni bo'lak-bo'lak yig'adi.
///
/// Markaziy gerb — vektor asset; hech qachon kesilmaydi (`clipBehavior: none`).
class Medal extends StatelessWidget {
  /// Medal diametri.
  final double size;

  /// Tanga ramka (0 → 1).
  final double ring;

  /// Bayroq lentalari (0 → 1).
  final double ribbon;

  /// Markaziy davlat gerbi (0 → 1).
  final double emblem;

  /// Yuqoridagi «XALQ» (0 → 1).
  final double banner;

  /// Pastdagi yoy matni «QABULXONASI» (0 → 1).
  final double arc;

  const Medal({
    super.key,
    required this.size,
    this.ring = 1,
    this.ribbon = 1,
    this.emblem = 1,
    this.banner = 1,
    this.arc = 1,
  });

  /// Davlat gerbi asseti (medal markazi).
  static const String gerbAsset = 'assets/images/gerb.svg';

  /// Login ekranidagi logotip o'lchami. Splash yakunida medal aynan shu
  /// o'lchamga kichrayadi — o'tish uzluksiz ko'rinadi.
  ///
  /// Kichraytirildi: kirish paneli yuqoriroq chiqib, barcha tugmalar
  /// (kirish · holat tekshirish · ro'yxatdan o'tish) scrollsiz sig'sin.
  static const double loginSize = 116;

  /// Logotipning **yuqori qirrasi** login ekranida qayerda turishi —
  /// foydalanish mumkin bo'lgan (SafeArea) balandlikning ulushi.
  ///
  /// Splash chiqish animatsiyasi medalni aynan shu nuqtaga olib keladi,
  /// shuning uchun ikkala ekran ham bitta konstantadan foydalanadi:
  /// birini o'zgartirsangiz, ikkinchisi avtomatik moslashadi.
  static const double loginTopFraction = 0.035;

  /// Gerb vektorini oldindan keshga oladi. Splash boshida bir marta
  /// chaqiriladi — logotip birinchi marta chizilganda kadr tushib
  /// qolmaydi (SVG tahlili og'ir, eski qurilmalarda seziladi).
  static Future<void> precache() async {
    const loader = SvgAssetLoader(gerbAsset);
    await svg.cache.putIfAbsent(loader.cacheKey(null), () => loader.loadBytes(null));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        // Gerb va soya hech qachon kesilmasin.
        clipBehavior: Clip.none,
        children: [
          if (ring > 0) _ringLayer(),
          if (ribbon > 0) _ribbonLayer(RibbonSide.left),
          if (ribbon > 0) _ribbonLayer(RibbonSide.right),
          if (emblem > 0) _emblemLayer(),
          if (banner > 0)
            CustomPaint(
              size: Size.square(size),
              painter: BannerTextPainter(text: 'XALQ', progress: banner),
            ),
          if (arc > 0)
            CustomPaint(
              size: Size.square(size),
              painter: ArcTextPainter(text: 'QABULXONASI', progress: arc),
            ),
        ],
      ),
    );
  }

  /// Tanga ramka — kirishda markazdan o'sib, yengil burilib joyiga tushadi.
  Widget _ringLayer() => Transform.rotate(
        angle: (1 - ring) * -0.14, // ~ −8° → 0°
        child: Transform.scale(
          scale: 0.6 + 0.4 * ring,
          child: Opacity(
            opacity: ring.clamp(0.0, 1.0),
            child: CustomPaint(
              size: Size.square(size),
              painter: CoinRingPainter(progress: ring),
            ),
          ),
        ),
      );

  /// Bayroq lentasi — chetdan ichkariga suzib kirib, markazidan yoziladi.
  Widget _ribbonLayer(RibbonSide side) {
    final dir = side == RibbonSide.left ? -1.0 : 1.0;
    return Transform.translate(
      offset: Offset(dir * (1 - ribbon) * size * 0.32, 0),
      child: Opacity(
        opacity: ribbon.clamp(0.0, 1.0),
        child: CustomPaint(
          size: Size.square(size),
          painter: FlagRibbonPainter(side: side, progress: ribbon),
        ),
      ),
    );
  }

  /// Markaziy davlat gerbi — yumshoq o'sib joyiga qo'nadi.
  Widget _emblemLayer() => Transform.scale(
        scale: 0.7 + 0.3 * emblem,
        child: Opacity(
          opacity: emblem.clamp(0.0, 1.0),
          child: SvgPicture.asset(
            gerbAsset,
            width: size * 0.40,
            height: size * 0.40,
            fit: BoxFit.contain,
          ),
        ),
      );
}
