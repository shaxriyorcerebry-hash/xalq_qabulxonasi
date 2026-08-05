import 'dart:io';

import 'package:flutter/material.dart';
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

/// Kichik bo'lim sarlavhasi.
class SectionLabel extends StatelessWidget {
  final String text;
  final IconData? icon;
  const SectionLabel(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    // Sarlavha fondan **ajralib** tursin — oq (surface) pill + yengil soya.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E3A6B).withValues(alpha: isDark ? 0.28 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: scheme.primary),
                const SizedBox(width: 7),
              ],
              Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: scheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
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
