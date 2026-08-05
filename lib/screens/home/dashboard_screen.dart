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
    final bottomClearance = 104.0 + MediaQuery.viewPaddingOf(context).bottom;

    return ListView(
      key: const ValueKey('dashboard-scroll'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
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
                    const Positioned(
                      top: -34,
                      right: -26,
                      child: GlassCircle(size: 130),
                    ),
                    const Positioned(
                      bottom: -46,
                      left: -20,
                      child: GlassCircle(size: 110, opacity: 0.06),
                    ),
                    // Tashkilot nomi — kartaning **tepasiga yopishgan** tab
                    // («Jonli» kabi): tepa burchaklar to'g'ri, pastki yumaloq.
                    Positioned(
                      top: 0,
                      left: 22,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 7),
                        decoration: const BoxDecoration(
                          color: Color(0x30FFFFFF),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(14),
                            bottomRight: Radius.circular(14),
                          ),
                        ),
                        child: Text(
                          AppConfig.orgShort,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 34, 22, 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${t.hello},',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  app.userName ?? (app.passport ?? t.citizen),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Profil rasmi — doira ichida (profilда tanlanadi, lokal).
                          // «sal pastroqda» — Row.end bilan pastki chetга tekislanadi.
                          GestureDetector(
                            onTap: app.isGuest
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const ProfileScreen(),
                                    ),
                                  ),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.4),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: app.avatarPath != null
                                  ? ProfileAvatar(
                                      path: app.avatarPath,
                                      size: 52,
                                      name: app.userName,
                                    )
                                  : CircleAvatar(
                                      radius: 26,
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                      child: const Icon(
                                        Icons.person,
                                        color: Colors.white,
                                        size: 30,
                                      ),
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
        const SizedBox(height: 14),

        // ── Faol talon mini-kartasi ──
        if (ticket != null) ...[
          FadeSlideIn(
            delay: const Duration(milliseconds: 90),
            child: _ActiveTicketCard(onTap: () => onGoToTab(1)),
          ),
          const SizedBox(height: 20),
        ],

        // ── Bottom bar'da yo'q bo'lgan ikki asosiy amal ──
        Row(
          children: [
            Expanded(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: _ActionTile(
                  key: const ValueKey('dashboard-action-murojaatlarim'),
                  icon: Icons.folder_copy_rounded,
                  color: const Color(0xFF00A96B),
                  label: t.navMurojaat,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MurojaatListScreen(asPage: true),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 270),
                child: _ActionTile(
                  key: const ValueKey('dashboard-action-ariza'),
                  icon: Icons.edit_note_rounded,
                  color: const Color(0xFF5B3DF5),
                  label: t.arizaTitle,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ArizaScreen()),
                  ),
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
              key: ValueKey('dashboard-info-${s.id}'),
              icon: s.icon,
              // Har bo'limga o'ziga xos rang — kartalar oddiy bo'lib qolmasin.
              color: _infoColors[i % _infoColors.length],
              title: s.title[lang] ?? '',
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => _infoDestination(s.id))),
            ),
          );
        }),
      ],
    );
  }
}

/// Ma'lumot bo'limlarining rangli ikonkalari — har bo'lim o'z rangida
/// (kartalar oddiy/xira bo'lib qolmasin).
const List<Color> _infoColors = [
  Color(0xFF1E5FBF), // ko'k
  Color(0xFF0E7490), // teal
  Color(0xFF00A96B), // yashil
  Color(0xFFD9822B), // to'q sariq
  Color(0xFF7C3AED), // binafsha
];

/// Ma'lumot bo'limining bitta qatori — oq karta + **rangli gradient ikonka**.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  const _InfoRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          // Temaga moslashadi — dark rejimda karta ham to'q bo'ladi.
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: isDark ? 0.28 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 66),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        // Rangli gradient — «arizalarim» kartasidagi kabi jonli.
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color, Color.lerp(color, Colors.black, 0.18)!],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(color: color.withValues(alpha: 0.32), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Icon(icon, size: 22, color: Colors.white),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 15,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.chevron_right,
                      size: 21,
                      color: scheme.onSurface.withValues(alpha: 0.42),
                    ),
                  ],
                ),
              ),
            ),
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
      return InfoPageScreen(
        page: InfoPage.values.firstWhere((p) => p.name == id),
      );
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
                    Text(
                      t.activeTicketTitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          ticket.number,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            meta.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: meta.color,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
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
  const _ActionTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final deep = Color.lerp(color, Colors.black, 0.12)!;
    return Tilt3D(
      maxTilt: 0.035,
      child: SizedBox(
        height: 126,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, deep],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: InkWell(
              onTap: onTap,
              child: Semantics(
                button: true,
                label: label,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      right: -24,
                      top: -18,
                      bottom: -18,
                      width: 112,
                      child: Transform.rotate(
                        angle: -0.04,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 51,
                      top: 17,
                      child: Container(
                        width: 24,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 14,
                      child: Icon(
                        icon,
                        size: 68,
                        color: Colors.white.withValues(alpha: 0.34),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 64, 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
