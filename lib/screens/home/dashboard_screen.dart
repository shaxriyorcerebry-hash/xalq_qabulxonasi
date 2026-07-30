import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../data/app_data.dart';
import '../../data/info_data.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/fx.dart';
import '../../widgets/status_meta.dart';
import '../ariza/ariza_screen.dart';
import '../info/info_pages.dart';
import '../murojaat/murojaat_list_screen.dart';
import '../profile/profile_screen.dart';

/// Asosiy (dashboard) — salom + faol talon + tezkor amallar + info yorliqlari.
class DashboardScreen extends StatelessWidget {
  final void Function(int tab) onGoToTab;
  const DashboardScreen({super.key, required this.onGoToTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final ticket = app.myTicket;

    // Bo'limlar ro'yxati ilovaga xos (serverdagi `sections` kiosk uchun
    // boshqacha bo'lingan: `jadval` bitta, bizda «Shaxsiy» va «Sayyor»
    // alohida). Bo'limlar **ichidagi kontent** esa serverdan olinadi.
    final sections = InfoData.sections;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // ── Salom banneri — jonli gradient + shisha doiralar + avatar ──
        Enter3D(
          child: Tilt3D(
            maxTilt: 0.03,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              // ⚡ Gradient **statik**: ilgari `AnimatedGradientBox` bu yerda
              // doimiy ishlab, har kadrda banner qayta chizilardi. Bosh ekran
              // hamisha ochiq turgani uchun bu drawer ochilishi va sahifa
              // o'tishlarini sekinlashtirardi.
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppGradients.brand,
                  ),
                ),
                child: Stack(
                  children: [
                    // Ikkita vazmin shisha doira — chuqurlik beradi, e'tibor
                    // tortmaydi (rasmiy ko'rinish).
                    const Positioned(top: -34, right: -26, child: GlassCircle(size: 130)),
                    const Positioned(bottom: -46, left: -20, child: GlassCircle(size: 110, opacity: 0.06)),
                    Padding(
                      padding: const EdgeInsets.all(22),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${t.hello},',
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14)),
                                const SizedBox(height: 3),
                                Text(
                                  app.userName ?? (app.passport ?? t.citizen),
                                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: 0.1),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(AppConfig.orgShort,
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),
                          // Profil rasmi — doira ichida (profilда tanlanadi, lokal).
                          // Bosilса profil ekrani ochiladi.
                          // ⚡ `Floating` olib tashlandi — u doimiy animatsiya
                          // bo'lgani uchun bosh ekran hech qachon "tinch"
                          // holatga o'tmasdi.
                          GestureDetector(
                              onTap: app.isGuest
                                  ? null
                                  : () => Navigator.of(context)
                                      .push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.18),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: app.avatarPath != null
                                    ? ProfileAvatar(path: app.avatarPath, size: 52, name: app.userName)
                                    : CircleAvatar(
                                        radius: 26,
                                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                                        child: const Icon(Icons.person, color: Colors.white, size: 30),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ── Faol talon mini-kartasi ──
        if (ticket != null) ...[
          FadeSlideIn(
            delay: const Duration(milliseconds: 90),
            child: _ActiveTicketCard(onTap: () => onGoToTab(2)),
          ),
          const SizedBox(height: 20),
        ],

        // ── Tezkor amallar (bottom bar'da yo'q bo'lganlar) ──
        FadeSlideIn(
          delay: const Duration(milliseconds: 140),
          child: SectionLabel(t.quickActions, icon: Icons.bolt),
        ),
        Row(
          children: [
            Expanded(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: _ActionTile(
                  icon: Icons.description_rounded,
                  color: AppColors.navy,
                  label: t.navMurojaat,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MurojaatListScreen(asPage: true))),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 270),
                child: _ActionTile(
                  // Ikkinchi karta boshqa aksentda — ikkalasi bir xil ko'k
                  // bo'lsa kartalar bir-biridan ajralmasdi.
                  icon: Icons.edit_note_rounded,
                  color: AppColors.teal,
                  label: t.arizaTitle,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ArizaScreen())),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Ma'lumot bo'limlari — **serverdan** (`/kiosk/info/sections`).
        // Tarmoq bo'lmasa oxirgi kesh, u ham bo'lmasa lokal zaxira ro'yxat
        // ishlatiladi: bo'limlar hech qachon yo'qolib qolmaydi.
        ...sections.indexed.map((entry) {
          final (i, s) = entry;
          return FadeSlideIn(
            delay: Duration(milliseconds: 390 + i * 60),
            begin: const Offset(0, 14),
            child: _InfoRow(
              icon: s.icon,
              title: s.title[lang] ?? '',
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => _infoDestination(s.id))),
            ),
          );
        }),
      ],
    );
  }
}

/// Ma'lumot bo'limining bitta qatori — neytral ikonka bloki · sarlavha · o'q.
/// Karta va chegara yo'q — qatorlarni faqat bo'shliq ajratadi.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _InfoRow({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 23, color: scheme.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, height: 1.25, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, size: 22, color: scheme.onSurface.withValues(alpha: 0.35)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ma'lumot kartasi bosilganda ochiladigan ekran. Shaxsiy/Sayyor qabul —
/// alohida ekranlar (avval «Ish vaqti» ichida edi, endi asosiy ma'lumotда);
/// qolganlari umumiy `InfoPageScreen`.
Widget _infoDestination(String id) {
  switch (id) {
    case 'shaxsiy':
      return const ShaxsiyQabulScreen();
    case 'sayyor':
      return const SayyorQabulScreen();
    default:
      return InfoPageScreen(page: InfoPage.values.firstWhere((p) => p.name == id));
  }
}

class _ActiveTicketCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ActiveTicketCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final ticket = app.myTicket!;
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.ticket(ticket.status, t);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: meta.color.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 8),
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
                  color: meta.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(meta.icon, color: meta.color, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.activeTicketTitle,
                        style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(ticket.number, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(width: 10),
                        Flexible(child: Text(meta.label, style: TextStyle(fontSize: 12.5, color: meta.color, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurface.withValues(alpha: 0.4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tilt3D(
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Column(
                children: [
                  Icon3D(icon: icon, color: color, size: 64),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
