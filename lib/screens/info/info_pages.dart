import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/content_store.dart';
import '../../core/l10n.dart';
import '../../data/app_data.dart';
import '../../data/info_data.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';

/// Kirish animatsiyasi qo'llaniladigan elementlar soni — taxminan bitta
/// ekranga sig'adigani. Qolganlari animatsiyasiz chiziladi.
///
/// ⚠️ Uzun ro'yxatda **har** elementga kechikish berish teskari ishlaydi:
/// `ListView` elementni faqat ekranga kirganda quradi, ya'ni kechikish
/// hisoblagichi ham **o'sha payt** boshlanadi. Sayyor qabulda 31 tashkilot
/// bor edi (`40·i` → oxirgisi 1.2 s) va fuqaro pastga scroll qilganda
/// kartalar o'rnida **bo'sh joy** ko'rar, ular sekin paydo bo'lardi.
const int _animatedCount = 6;

/// Ro'yxat elementini kirish animatsiyasiga o'raydi — faqat birinchi
/// [_animatedCount] tasini. Qolganlari darhol, kechikishsiz chiziladi.
Widget _staggered(int i, Widget child, {int stepMs = 40, int baseMs = 0}) => i < _animatedCount
    ? FadeSlideIn(delay: Duration(milliseconds: baseMs + stepMs * i), child: child)
    : child;

/// Bo'lim tugmalari urg'u ranglari (info_kiosk bilan bir xil).
const List<Color> _personalAccent = [Color(0xFF1E4B8F), Color(0xFF2563EB)];
const List<Color> _sayyorAccent = [Color(0xFF0E7490), Color(0xFF0891B2)];

/// Ma'lumot bo'limlari (info_kiosk home ekranidan ko'chirilgan, AI'siz —
/// AI maslahatchi ilovada alohida tab).
enum InfoPage { qabul, jadval, faq, contact }

class InfoPageScreen extends StatelessWidget {
  final InfoPage page;
  const InfoPageScreen({super.key, required this.page});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;

    final titles = {
      InfoPage.qabul: t.drawerQabul,
      InfoPage.jadval: t.drawerJadval,
      InfoPage.faq: t.drawerFaq,
      InfoPage.contact: t.drawerContact,
    };

    return Scaffold(
      appBar: AppBar(title: Text(titles[page]!)),
      body: SafeArea(
        child: switch (page) {
          InfoPage.qabul => _QabulBody(lang: lang, t: t),
          InfoPage.jadval => _JadvalHub(t: t),
          InfoPage.faq => _FaqBody(lang: lang),
          InfoPage.contact => _ContactBody(t: t),
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Qabul tartibi — bosqichlar + hujjatlar + qonuniy eslatma
// ════════════════════════════════════════════════════════════════════

/// Kerakli hujjatlar qatorlari uchun matnga mos ikonka + rang.
const List<IconData> _docIcons = [
  Icons.badge_outlined, // pasport / ID
  Icons.edit_document, // yozma murojaat
  Icons.handshake_outlined, // ishonchnoma (vakil)
  Icons.folder_open_outlined, // avvalgi hujjatlar
];
const List<Color> _docColors = [
  Color(0xFF1E5FBF),
  Color(0xFF00A96B),
  Color(0xFF7C3AED),
  Color(0xFF0E7490),
];

class _QabulBody extends StatelessWidget {
  final Lang lang;
  final Tr t;
  const _QabulBody({required this.lang, required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Kontent serverdan (`/kiosk/info/reception`); kelmasa — lokal zaxira.
    final remote = context.watch<ContentStore>().reception;
    final steps = remote != null && remote.steps.isNotEmpty
        ? remote.steps.map((s) => s[lang] ?? '').toList()
        : InfoData.qabulSteps[lang]!;
    final docs = remote != null && remote.docs.isNotEmpty
        ? remote.docs.map((d) => d[lang] ?? '').toList()
        : InfoData.qabulDocs[lang]!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // ── Bosqichlar: gradientli raqamli doiralar ──
        FadeSlideIn(child: SectionLabel(t.stepsTitle, icon: Icons.list_alt)),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: _personalAccent,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _personalAccent.first.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(steps[i],
                                style: const TextStyle(fontSize: 14, height: 1.45)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),

        // ── Kerakli hujjatlar ──
        FadeSlideIn(
          delay: const Duration(milliseconds: 140),
          child: SectionLabel(t.docsTitle, icon: Icons.folder_outlined),
        ),
        ...docs.indexed.map((e) {
          final (i, doc) = e;
          final docIcon = _docIcons[i % _docIcons.length];
          final docColor = _docColors[i % _docColors.length];
          return _staggered(
            i,
            baseMs: 180,
            stepMs: 50,
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  // Oq karta + yengil soya — matn fondan ajralib turadi.
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF0E3A6B).withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Matnga mos rangli ikonka.
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: docColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(docIcon, size: 21, color: docColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(doc, style: const TextStyle(fontSize: 14, height: 1.4)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 14),

        // ── Qonuniy eslatma (sariq panel + konstitutsiya kitobi) ──
        FadeSlideIn(
          delay: const Duration(milliseconds: 420),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3A2F14) : const Color(0xFFFFF7E6),
              border: Border.all(color: isDark ? const Color(0xFF5C4A1F) : const Color(0xFFF0DFB4)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Stack(
              children: [
                // Konstitutsiya kitobi — burchakda vazmin bezak (illyustratsiya).
                Positioned(
                  right: -14,
                  bottom: -16,
                  child: Icon(
                    Icons.menu_book_rounded,
                    size: 96,
                    color: (isDark ? const Color(0xFFE7C86B) : const Color(0xFF7A5B12)).withValues(alpha: 0.10),
                  ),
                ),
                Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Konstitutsiya kitobi ikonkasi (oldingi bolg'a o'rniga).
                    Icon(Icons.menu_book_rounded,
                        size: 20, color: isDark ? const Color(0xFFE7C86B) : const Color(0xFF7A5B12)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.lawRef,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: isDark ? const Color(0xFFE7C86B) : const Color(0xFF7A5B12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  t.qabulNote,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: isDark ? const Color(0xFFE0D3AE) : const Color(0xFF7A5B12),
                  ),
                ),
              ],
            ),
              ],
            ),
          ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Jadval — hub: ish vaqti + 2 ta katta bo'lim tugmasi (info_kiosk kabi)
// ════════════════════════════════════════════════════════════════════
class _JadvalHub extends StatelessWidget {
  final Tr t;
  const _JadvalHub({required this.t});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppState>().lang;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // ── Ish vaqti ──
        FadeSlideIn(child: SectionLabel(t.workHoursTitle, icon: Icons.access_time)),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: Card(
            child: Column(
              children: InfoData.workRows[lang]!.indexed.map((e) {
                final (i, row) = e;
                return Column(
                  children: [
                    if (i > 0) const Divider(height: 1, indent: 14, endIndent: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      child: Row(
                        children: [
                          Expanded(child: Text(row[0], style: const TextStyle(fontSize: 14))),
                          Text(row[1],
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // ── Ikki bo'lim tugmasi ──
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: _SectionButton(
            icon: Icons.co_present_outlined,
            title: t.jadvalPersonal,
            subtitle: t.shaxsiyDesc,
            accent: _personalAccent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ShaxsiyQabulScreen()),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          delay: const Duration(milliseconds: 220),
          child: _SectionButton(
            icon: Icons.tour_outlined,
            title: t.jadvalMobile,
            subtitle: t.chooseOrg,
            accent: _sayyorAccent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SayyorQabulScreen()),
            ),
          ),
        ),
      ],
    );
  }
}

/// Katta bo'lim tugmasi — gradientli ikonka + sarlavha + o'q (info_kiosk kabi).
class _SectionButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> accent;
  final VoidCallback onTap;

  const _SectionButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // `Tilt3D` ataylab ishlatilmaydi: bu tugmalar uzun ro'yxatda (sayyor
    // qabulda 30+ tashkilot) takrorlanadi. `InkWell` bosish javobi yetarli.
    return Pressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: accent,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.first.withValues(alpha: 0.38),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 30, color: Colors.white),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              color: scheme.primary)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 12.5,
                              height: 1.3,
                              color: scheme.onSurface.withValues(alpha: 0.6))),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.first.withValues(alpha: 0.12),
                  ),
                  child: Icon(Icons.arrow_forward_rounded, size: 20, color: accent.first),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Shaxsiy qabul — rahbariyat jadvali
// ════════════════════════════════════════════════════════════════════
class ShaxsiyQabulScreen extends StatelessWidget {
  const ShaxsiyQabulScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    // Jadval serverdan (`/kiosk/info/reception-schedule`); kelmasa — zaxira.
    final remote = context.watch<ContentStore>().receptionSchedule;
    final officials = remote != null && remote.officials.isNotEmpty
        ? remote.officials
            .map((o) => QabulOfficial(
                  o.fullName[lang] ?? '',
                  o.position[lang] ?? '',
                  o.receptionDay[lang] ?? '',
                  o.time,
                  o.phone,
                ))
            .toList()
        : InfoData.shaxsiyQabul;
    final intro = remote?.intro[lang];
    final note = remote?.note[lang];

    return Scaffold(
      appBar: AppBar(title: Text(t.jadvalPersonal)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Kirish matni
            FadeSlideIn(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _personalAccent.first.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  (intro == null || intro.isEmpty) ? t.shaxsiyIntro : intro,
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ...officials.indexed.map((e) {
              final (i, o) = e;
              return _staggered(
                i,
                baseMs: 60,
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Bosh harflar avatari
                              Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: _personalAccent,
                                  ),
                                ),
                                child: Text(
                                  _initials(o.name),
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(o.name,
                                        style: const TextStyle(
                                            fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.25)),
                                    const SizedBox(height: 3),
                                    Text(o.position,
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.35,
                                            color: scheme.onSurface.withValues(alpha: 0.65))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 10),
                          _metaRow(context, Icons.event, o.day),
                          const SizedBox(height: 6),
                          _metaRow(context, Icons.schedule, o.time),
                          const SizedBox(height: 6),
                          _metaRow(context, Icons.call_outlined, o.phone),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 6),
            FadeSlideIn(
              delay: const Duration(milliseconds: 420),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 19, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (note == null || note.isEmpty) ? t.shaxsiyNote : note,
                        style: const TextStyle(fontSize: 12.5, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts[0].characters.first + parts[1].characters.first).toUpperCase();
  }

  Widget _metaRow(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Sayyor qabul — tashkilotlar → chiqishlar
// ════════════════════════════════════════════════════════════════════
class SayyorQabulScreen extends StatelessWidget {
  const SayyorQabulScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;

    // Sayyor qabul jadvali serverdan (`/kiosk/info/mobile-schedule`) —
    // sanalar tez eskirgani uchun bu bo'lim jonli bo'lishi ayniqsa muhim.
    final remote = context.watch<ContentStore>().mobileSchedule;
    final orgs = remote != null && remote.orgs.isNotEmpty
        ? remote.orgs
            .map((o) => SayyorOrg(
                  o.name[lang] ?? '',
                  o.icon,
                  // Serverda vaqt maydoni yo'q — o'rniga hudud ko'rsatiladi
                  // (sana yonida), aniq manzil esa pastki qatorda.
                  o.visits
                      .map((v) => SayyorVisit(
                            v.label,
                            v.region[lang] ?? '',
                            v.place[lang] ?? '',
                          ))
                      .toList(),
                ))
            .toList()
        : InfoData.sayyorQabul;

    return Scaffold(
      appBar: AppBar(title: Text(t.jadvalMobile)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FadeSlideIn(child: SectionLabel(t.chooseOrg, icon: Icons.tour_outlined)),
            ...orgs.indexed.map((e) {
              final (i, org) = e;
              return _staggered(
                i,
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _OrgButton(
                    org: org,
                    label: '${org.visits.length} ${t.visitsCount}',
                    onTap: () => _showVisits(context, org, t),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showVisits(BuildContext context, SayyorOrg org, Tr t) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _sayyorAccent,
                      ),
                    ),
                    child: Icon(org.icon, size: 24, color: Colors.white),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(org.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 2),
                        Text('${org.visits.length} ${t.visitsCount}',
                            style: TextStyle(
                                fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...org.visits.map((v) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.event, size: 18, color: _sayyorAccent.first),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(v.date,
                                        style: const TextStyle(
                                            fontSize: 13.5, fontWeight: FontWeight.w800)),
                                    const SizedBox(width: 10),
                                    Text(v.time,
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: scheme.onSurface.withValues(alpha: 0.65))),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(v.place, style: const TextStyle(fontSize: 13, height: 1.35)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }
}

/// Sayyor tashkilot tugmasi — gradientli ikonka + nom + chiqishlar soni.
class _OrgButton extends StatelessWidget {
  final SayyorOrg org;
  final String label;
  final VoidCallback onTap;
  const _OrgButton({required this.org, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // `Tilt3D` ataylab ishlatilmaydi: bu tugmalar uzun ro'yxatda (sayyor
    // qabulda 30+ tashkilot) takrorlanadi. `InkWell` bosish javobi yetarli.
    return Pressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              // Oq karta + yengil soya (bordersiz) — asosiy ekrandagi bo'limlar
              // kabi bir-biridan ajralib turadi.
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0E3A6B).withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _sayyorAccent,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _sayyorAccent.first.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(org.icon, size: 26, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(org.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.25)),
                      const SizedBox(height: 3),
                      Text(label,
                          style: TextStyle(
                              fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: scheme.onSurface.withValues(alpha: 0.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// FAQ (akkordeon)
// ════════════════════════════════════════════════════════════════════
class _FaqBody extends StatelessWidget {
  final Lang lang;
  const _FaqBody({required this.lang});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Savol-javob serverdan (`/kiosk/info/faq`); kelmasa — lokal zaxira.
    final remote = context.watch<ContentStore>().faq;
    final items = remote.isNotEmpty
        ? remote.map((f) => [f.question[lang] ?? '', f.answer[lang] ?? '']).toList()
        : InfoData.faq[lang]!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: items.indexed.map((e) {
        final (i, qa) = e;
        return _staggered(
          i,
          stepMs: 60,
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Icon(Icons.help_outline, color: scheme.primary),
                  title: Text(qa[0],
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(qa[1],
                          style: TextStyle(
                              fontSize: 13.5, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.8))),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Bog'lanish
// ════════════════════════════════════════════════════════════════════
/// Qabulxona joylashuvi — **statik xarita rasmi** (OSM, info_kiosk'dan).
/// Atrofdagi manzillar (ko'chalar, Prezident maktabi va h.k.) rasmda ko'rinadi.
/// Tarmoq kutilmaydi — ilova oflaynda ham darhol ochiladi.
class _LocationPanel extends StatelessWidget {
  const _LocationPanel({required this.address});
  final String address;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 230,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(AppConfig.mapAsset, fit: BoxFit.cover),
            // Bino belgisi — rasm ichidagi aniq nisbiy nuqtada (uchi binoda).
            Align(
              alignment: Alignment(
                AppConfig.mapPinX * 2 - 1,
                AppConfig.mapPinY * 2 - 1,
              ),
              child: const FractionalTranslation(
                translation: Offset(0, -0.5),
                child: Icon(Icons.location_on, size: 46, color: Color(0xFFD11F2F), shadows: [
                  Shadow(color: Color(0x59000000), blurRadius: 10, offset: Offset(0, 4)),
                ]),
              ),
            ),
            // Manzil chipi.
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [BoxShadow(color: Color(0x26062040), blurRadius: 12, offset: Offset(0, 4))],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.place_outlined, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(address, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
            ),
            // OpenStreetMap attributsiyasi (rasm litsenziyasi talabi).
            Positioned(
              right: 6,
              bottom: 2,
              child: Text('© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 9.5, color: const Color(0xFF26415F).withValues(alpha: 0.6))),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactBody extends StatelessWidget {
  final Tr t;
  const _ContactBody({required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<AppState>().lang;

    // Aloqa ma'lumotlari serverdan (`/kiosk/info/config`) — telefon yoki
    // manzil o'zgarsa yangi build shart emas. Kelmasa lokal qiymat.
    final cfg = context.watch<ContentStore>().contact;
    String pick(String? remote, String local) =>
        (remote == null || remote.isEmpty) ? local : remote;

    final address = pick(cfg?.address[lang], AppConfig.address);
    final rows = <(IconData, String, String)>[
      (Icons.place_outlined, t.addressLabel, address),
      (Icons.call_outlined, t.phoneLabel2, pick(cfg?.phone, AppConfig.phone)),
      (Icons.support_agent_outlined, t.trustPhoneLabel, pick(cfg?.trustPhone, AppConfig.trustPhone)),
      (Icons.mail_outline, t.emailLabel, AppConfig.email),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // ── Sputnik lokatsiya paneli (info_kiosk'dan moslashtirildi) ──
        FadeSlideIn(child: _LocationPanel(address: address)),
        const SizedBox(height: 14),
        ...rows.indexed.map((e) {
          final (i, r) = e;
          final (icon, label, value) = r;
          return _staggered(
            i,
            stepMs: 60,
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(icon, color: scheme.primary, size: 21),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                            const SizedBox(height: 2),
                            Text(value,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        FadeSlideIn(
          delay: const Duration(milliseconds: 280),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_outlined, color: scheme.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${t.workHoursLabel}: '
                    '${pick(cfg?.workHours[lang], InfoData.workRows[Lang.uz]![0][1])}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
