import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';

/// Til tanlagich — segmentli kichik tugmalar (UZ / RU / EN).
class LanguageSwitch extends StatelessWidget {
  final bool compact;
  const LanguageSwitch({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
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
                color: selected ? scheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.6),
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: scheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

/// Brend logosi (yumaloq).
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    // Rasmni kerakli o'lchamda dekodlash — katta PNG xotirani band qilmasin.
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/xalq_qabulxona_icon.png',
        fit: BoxFit.cover,
        cacheWidth: (size * dpr).ceil(),
        errorBuilder: (context, error, stack) => Container(
          color: Theme.of(context).colorScheme.primary,
          child: const Icon(Icons.account_balance, color: Colors.white),
        ),
      ),
    );
  }
}

/// Profil rasmi — doira ichida. Rasm bo'lmasa ism bosh harflari ko'rsatiladi.
///
/// Rasm **lokal** fayl (qurilmada saqlanadi, serverga yuborilmaydi).
class ProfileAvatar extends StatelessWidget {
  final String? path;
  final double size;
  final String? name;

  const ProfileAvatar({super.key, required this.path, this.size = 44, this.name});

  /// Ismdan bosh harflar (masalan "Valiyev Ali" → "VA").
  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.characters.take(1).toString().toUpperCase();
    return (parts[0].characters.take(1).toString() + parts[1].characters.take(1).toString()).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = path == null ? null : File(path!);
    final hasImage = file != null && file.existsSync();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primary.withValues(alpha: 0.12),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.35), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? Image.file(
              file,
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Xotira uchun: rasm ekrandagi o'lchamda dekodlanadi.
              cacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
              errorBuilder: (_, _, _) => Icon(Icons.person, size: size * 0.55, color: scheme.primary),
            )
          : (_initials.isEmpty
              ? Icon(Icons.person, size: size * 0.55, color: scheme.primary)
              : Text(
                  _initials,
                  style: TextStyle(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                )),
    );
  }
}
