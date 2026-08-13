import 'package:flutter/material.dart';

import '../widgets/fx.dart';

/// Brend ranglari — **rasmiy davlat platformasi** uslubi.
///
/// Palitra ataylab tor: bitta ko'k oila (brend) + neytral kulranglar +
/// uchta status signali. Dekorativ ko'p rang yo'q — rang faqat ma'no
/// tashiganda ishlatiladi (holat, xato, ogohlantirish).
///
/// Splash, login va bosh ekran banneri bir xil `navy → blue` oilasida —
/// ilova ochilishidan boshlab yagona vizual chiziq.
class AppColors {
  AppColors._();

  // ── 1. Brend ko'k oilasi ──
  static const Color navy = Color(0xFF0E3A6B); // asosiy — splash bilan bir xil
  static const Color navyDeep = Color(0xFF0A2A50); // eng to'q
  static const Color blue = Color(0xFF1E5FBF); // yorqin urg'u
  static const Color sky = Color(0xFF4C8DE0); // dark rejim asosiysi
  static const Color skyLight = Color(0xFF7FB0EA); // dark rejim ikkilamchisi

  /// Ikkilamchi aksent — bosh ekrandagi «Ariza yuborish» kartasi uchun.
  /// Ko'k oilaga yaqin (rasmiy ohang saqlanadi), lekin `navy` dan aniq
  /// farq qiladi.
  static const Color teal = Color(0xFF0E7490);

  // ── 2. Status signallari (dekorativ emas — faqat ma'no) ──
  static const Color success = Color(0xFF1E8E5F);
  static const Color warning = Color(0xFFD79412);
  static const Color danger = Color(0xFFC94A4A);

  // ── 3. Neytral (light) ──
  static const Color lightBg = Color(0xFFF4F6FA);
  static const Color lightSurface = Colors.white;
  static const Color lightBorder = Color(0xFFE2E7F0);

  // ── 4. Neytral (dark) ──
  static const Color darkBg = Color(0xFF0B1017);
  static const Color darkSurface = Color(0xFF141C28);
  static const Color darkElevated = Color(0xFF1B2634);
  static const Color darkBorder = Color(0xFF25313F);
}

/// Brend gradientlari — banner, drawer foni va 3D ikonkalar uchun.
/// Hammasi bitta ko'k oila ichida: ilova bo'ylab bir xil "mato".
class AppGradients {
  AppGradients._();

  /// Asosiy brend gradienti — hero banner, drawer, login foni.
  static const List<Color> brand = [AppColors.navy, AppColors.blue];

  /// Uning sekin "nafas" juftligi (AnimatedGradientBox B holati).
  static const List<Color> brandAlt = [AppColors.navyDeep, Color(0xFF2A6BC9)];

  /// **Amal tugmalari** (`FilledButton`) va drawer foni — bir xil gradient.
  /// Ilgari tugmalar tekis `navy` bilan to'ldirilardi: ekrandagi boshqa
  /// brend yuzalari (banner, drawer, kartalar) gradientli bo'lgani uchun
  /// bu tekis blok ular bilan "tushmasdi".
  static const List<Color> action = [AppColors.navyDeep, AppColors.blue];

  /// Shu gradientning tayyor `LinearGradient` ko'rinishi — to'ldirilgan
  /// bloklar (tugma, chek belgisi, avatar beji) uchun.
  static const LinearGradient actionFill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: action,
  );

  /// Splash foni — login bilan uzluksiz ko'rinishi uchun.
  static const List<Color> splash = [
    AppColors.navy,
    AppColors.navyDeep,
    Color(0xFF071A33),
  ];
}

class AppTheme {
  AppTheme._();

  // Memoizatsiya — til/tema almashganda ThemeData qayta qurilmasin.
  static ThemeData? _lightCache;
  static ThemeData? _darkCache;

  static ThemeData light() => _lightCache ??= _buildLight();
  static ThemeData dark() => _darkCache ??= _buildDark();

  static ThemeData _buildLight() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.navy,
      secondary: AppColors.blue,
      surface: AppColors.lightSurface,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF7F9FC),
      onSurface: const Color(0xFF17202B),
      outlineVariant: AppColors.lightBorder,
      error: AppColors.danger,
    );
    return _base(scheme, AppColors.lightBg, AppColors.lightBorder);
  }

  static ThemeData _buildDark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.sky,
      secondary: AppColors.skyLight,
      surface: AppColors.darkSurface,
      surfaceContainerLowest: AppColors.darkBg,
      surfaceContainerLow: AppColors.darkElevated,
      onSurface: const Color(0xFFE7EDF4),
      outlineVariant: AppColors.darkBorder,
    );
    return _base(scheme, AppColors.darkBg, AppColors.darkBorder);
  }

  static ThemeData _base(ColorScheme scheme, Color bg, Color border) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Roboto',
      splashFactory: InkSparkle.splashFactory,
      // Sahifalar orasida 3D perspektiv o'tish — yangi sahifa chuqurlikdan
      // ko'tarilib kiradi, eski sahifa yumshoq orqaga cho'kadi (fx.dart).
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: Depth3DPageTransitionsBuilder(),
        TargetPlatform.iOS: Depth3DPageTransitionsBuilder(),
        TargetPlatform.windows: Depth3DPageTransitionsBuilder(),
        TargetPlatform.macOS: Depth3DPageTransitionsBuilder(),
        TargetPlatform.linux: Depth3DPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        // Oq (surface) header + yumshoq soya — sahifa fonidan ajralib turadi
        // (ilgari fon bilan bir xil bo'lib «yo'qolib» qolardi).
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 3,
        scrolledUnderElevation: 3,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: 0.20),
        centerTitle: false,
        // Header pastki qirralari yumaloq — kontent "ostiga kirib" ketmaydi.
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      // ── Minimalistik: chegara o'rniga yumshoq to'ldirish + yengil soya ──
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: AppColors.navy.withValues(alpha: isDark ? 0 : 0.07),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      // Ajratgichlar deyarli ko'rinmas — bo'shliq ajratadi, chiziq emas.
      dividerTheme: DividerThemeData(
        color: border.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      // Maydonlar yumshoq to'ldirilgan + **ingichka chegara** — bo'sh maydon
      // ham fondan ajralib turadi (rasmiy formalar uslubi). Fokusda chegara
      // brend rangiga o'tadi.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkElevated : const Color(0xFFF2F5FA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      // Tugma **gradient** bilan to'ldiriladi (banner/drawer bilan bir xil
      // mato). `backgroundBuilder` — tugmaning o'z fonini almashtiradi,
      // shuning uchun `backgroundColor` shaffof qoladi. Bosilish va o'chiq
      // holatlar gradientning o'zida ko'rsatiladi (splash ustidan chizilmaydi).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.75),
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ).copyWith(
          backgroundBuilder: (context, states, child) {
            final disabled = states.contains(WidgetState.disabled);
            final pressed = states.contains(WidgetState.pressed);
            final colors = AppGradients.action
                .map((c) => disabled
                    ? Color.lerp(c, isDark ? AppColors.darkElevated : const Color(0xFF9AA6B8), 0.62)!
                    : pressed
                        ? darkenColor(c, 0.06)
                        : c)
                .toList();
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
              child: child,
            );
          },
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        height: 68,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.55),
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6),
          );
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
