import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../splash/medal.dart';

/// Til tanlagich — segmentli kichik tugmalar (UZ / RU / EN).
///
/// [onDark] — to'q ko'k fon ustida (drawer, login) oq uslubga o'tadi.
class LanguageSwitch extends StatelessWidget {
  final bool compact;
  final bool onDark;
  const LanguageSwitch({super.key, this.compact = false, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.14) : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: Lang.values.map((l) {
          final selected = app.lang == l;
          return GestureDetector(
            onTap: () => app.setLang(l),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 13, vertical: 7),
              decoration: BoxDecoration(
                color: selected
                    ? (onDark ? Colors.white : scheme.primary)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? (onDark ? AppColors.navy : Colors.white)
                      : (onDark
                          ? Colors.white.withValues(alpha: 0.85)
                          : scheme.onSurface.withValues(alpha: 0.6)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Ekran sarlavhasi + ixtiyoriy tavsif.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  const ScreenHeader({super.key, required this.title, this.subtitle, this.icon});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: scheme.primary, size: 22),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.1),
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35),
          ),
        ],
      ],
    );
  }
}

/// Kichik bo'lim sarlavhasi — **bosh harfli, kengaytirilgan, xira**.
///
/// Ilgari oq "pill" edi: kartalar ham oq bo'lgani uchun sarlavha ular bilan
/// bir xil vaznda ko'rinardi. Endi u shunchaki ro'yxat ustidagi ingichka
/// yozuv — kartalar yakka o'zi urg'uni oladi. O'ng chetda ixtiyoriy [meta]
/// (masalan «1 / 2 to'ldirilgan»).
class SectionLabel extends StatelessWidget {
  final String text;
  final IconData? icon;
  final String? meta;
  const SectionLabel(this.text, {super.key, this.icon, this.meta});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.25,
      color: scheme.onSurface.withValues(alpha: 0.45),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: scheme.onSurface.withValues(alpha: 0.42)),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(text.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
          if (meta != null) Text(meta!, style: style.copyWith(letterSpacing: 0.4)),
        ],
      ),
    );
  }
}

/// Ro'yxat ostidagi tushuntirish qatori — ⓘ ikonka + xira matn.
/// [leading] berilsa ikonka o'rniga qo'yiladi (masalan saqlash indikatori).
class InfoNote extends StatelessWidget {
  final String text;
  final Widget? leading;
  const InfoNote(this.text, {super.key, this.leading});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: leading ??
                Icon(Icons.info_outline_rounded, size: 15, color: scheme.onSurface.withValues(alpha: 0.42)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11.5, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.55)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sahifa boshi — **brend ko'k blok**: orqaga tugmasi + sarlavha, ostida
/// ixtiyoriy tavsif yoki maxsus kontent (profil avatari kabi).
///
/// AppBar o'rnini bosadi: sarlavha va hero bitta yaxlit ko'k maydon bo'lib
/// ko'rinadi, pastki qirralari yumaloq — ostidagi yorug' varaqdan ajraladi.
class PageHero extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Sarlavha ostidagi to'liq maxsus kontent (berilsa [subtitle] o'rnini oladi).
  final Widget? child;

  const PageHero({super.key, required this.title, this.subtitle, this.child});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ko'k blok ustida status bar belgilari oq bo'lishi kerak.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppGradients.actionFill),
          child: Stack(
            children: [
              const Positioned.fill(child: _HeroGlow()),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const _HeroBack(),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (child != null)
                        Padding(padding: const EdgeInsets.only(top: 16), child: child!)
                      else if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(52, 6, 0, 0),
                          child: Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero'dagi orqaga tugmasi — yumaloq kvadrat, yarim shaffof oq.
class _HeroBack extends StatelessWidget {
  const _HeroBack();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => Navigator.of(context).maybePop(),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back_rounded, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

/// Hero fonidagi vazmin doiralar — chuqurlik beradi, e'tibor tortmaydi.
class _HeroGlow extends StatelessWidget {
  const _HeroGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -40,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.035),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Brend logosi — ilovaning **yagona** logotipi.
///
/// Ilgari bu yerda alohida PNG ishlatilardi, splash va login esa [Medal]
/// chizardi: bir ilovada ikki xil logotip ko'rinardi (ranglari va nisbatlari
/// farq qilardi). Endi hamma joyda aynan bitta manba — [Medal].
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: Medal(size: size));
}

/// Profil rasmi — doira ichida. Rasm bo'lmasa ism bosh harflari ko'rsatiladi.
///
/// Rasm **lokal** fayl (qurilmada saqlanadi, serverga yuborilmaydi).
class ProfileAvatar extends StatelessWidget {
  final String? path;
  final double size;
  final String? name;

  /// To'q ko'k fon ustida (drawer) — oq bosh harflar va yorug' to'ldirish.
  final bool onDark;

  const ProfileAvatar({super.key, required this.path, this.size = 44, this.name, this.onDark = false});

  /// Ismdan bosh harflar (masalan "Valiyev Ali" → "VA").
  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.characters.take(1).toString().toUpperCase();
    return (parts[0].characters.take(1).toString() + parts[1].characters.take(1).toString()).toUpperCase();
  }

  /// Rasm yo'q / o'qilmaganda ko'rinadigan zaxira (bosh harflar yoki ikonka).
  Widget _fallback(Color accent) => _initials.isEmpty
      ? Icon(Icons.person, size: size * 0.55, color: accent)
      : Text(
          _initials,
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = onDark ? Colors.white : scheme.primary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onDark
            ? Colors.white.withValues(alpha: 0.18)
            : scheme.primary.withValues(alpha: 0.12),
        border: onDark
            ? null
            : Border.all(color: scheme.primary.withValues(alpha: 0.35), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      // `existsSync()` (UI thread'da disk stat) o'rniga to'g'ridan-to'g'ri
      // `Image.file` — fayl yo'q/buzuq bo'lsa `errorBuilder` zaxirani ko'rsatadi.
      child: path == null
          ? _fallback(accent)
          : Image.file(
              File(path!),
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Xotira uchun: rasm ekrandagi o'lchamda dekodlanadi.
              cacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
              errorBuilder: (_, _, _) => _fallback(accent),
            ),
    );
  }
}
