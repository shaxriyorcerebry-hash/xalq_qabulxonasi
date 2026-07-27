import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/custom_3d_drawer.dart';
import 'info/info_pages.dart';
import 'profile/profile_screen.dart';
import 'status_check/status_check_screen.dart';

/// 3D drawer ichidagi menyu — sahifa **ostida** turadi.
///
/// Tuzilishi (yuqoridan pastga):
///  • profil sarlavhasi — doiraviy avatar + ism
///  • bo'limlar ro'yxati (tanlangani **pill** bilan ajraladi)
///  • til / tungi rejim
///  • pastga mahkamlangan «Chiqish»
class DrawerMenu extends StatefulWidget {
  const DrawerMenu({super.key});

  @override
  State<DrawerMenu> createState() => _DrawerMenuState();
}

class _DrawerMenuState extends State<DrawerMenu> {
  /// Tanlangan band — bosilganda pill shu bandga ko'chadi.
  int _selected = 0;

  /// Bo'limni ochadi: drawer **yopilmaydi** — o'rniga menyu paneli butun
  /// ekranga **kengayadi** va bo'lim shundan chiqadi. Orqaga qaytilganda
  /// animatsiya teskari ijro etilib, ochiq drawer qayta ko'rinadi.
  void _go(BuildContext context, Widget screen) {
    final drawer = Custom3DDrawer.of(context);
    Navigator.of(context).push(
      drawerExpandRoute(page: screen, panelWidth: drawer.panelWidth),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    // Bo'limlar: (ikonka, nom, ochiladigan ekran)
    final items = <(IconData, String, Widget)>[
      if (!app.isGuest) (Icons.person_outline, t.profileTitle, const ProfileScreen()),
      (Icons.travel_explore_outlined, t.drawerStatusCheck, const StatusCheckScreen()),
      (Icons.help_outline, t.drawerFaq, const InfoPageScreen(page: InfoPage.faq)),
      (Icons.place_outlined, t.drawerContact, const InfoPageScreen(page: InfoPage.contact)),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Profil sarlavhasi ──
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 22, 8, 18),
              child: Row(
                children: [
                  ProfileAvatar(path: app.avatarPath, size: 54, name: app.userName),
                  const SizedBox(width: 13),
                  // Faqat ism — PINFL maxfiy, u faqat profil ekranida ko'rinadi.
                  Expanded(
                    child: Text(
                      app.userName ?? t.guestBtn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.25),
                    ),
                  ),
                ],
              ),
            ),

            // ── Bo'limlar ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 8),
                children: [
                  for (var i = 0; i < items.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 40 * i),
                      begin: const Offset(18, 0),
                      child: _MenuTile(
                        icon: items[i].$1,
                        label: items[i].$2,
                        selected: _selected == i,
                        onTap: () {
                          setState(() => _selected = i);
                          _go(context, items[i].$3);
                        },
                      ),
                    ),

                  const SizedBox(height: 10),
                  Divider(color: scheme.outlineVariant.withValues(alpha: 0.5), height: 20),

                  // ── Til ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                    child: Row(
                      children: [
                        Icon(Icons.language, size: 21, color: scheme.onSurface.withValues(alpha: 0.75)),
                        const SizedBox(width: 14),
                        Text(t.language, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                        const Spacer(),
                        const LanguageSwitch(compact: true),
                      ],
                    ),
                  ),

                  // ── Tungi rejim ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
                    child: Row(
                      children: [
                        Icon(
                          app.isDark ? Icons.dark_mode : Icons.light_mode_outlined,
                          size: 21,
                          color: scheme.onSurface.withValues(alpha: 0.75),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(t.darkMode, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                        ),
                        Switch(value: app.isDark, onChanged: app.setDark),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Pastga mahkamlangan «Chiqish» ──
            Divider(color: scheme.outlineVariant.withValues(alpha: 0.5), height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: _MenuTile(
                icon: Icons.power_settings_new_rounded,
                label: t.logout,
                danger: true,
                onTap: () => _confirmLogout(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final app = context.read<AppState>();
    final t = app.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.logout),
        content: Text(t.logoutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.logout),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    // Avval drawer yopiladi — shundan keyingina ekran almashadi.
    Custom3DDrawer.of(context).close();
    await Future.delayed(const Duration(milliseconds: 300));
    app.logout();
  }
}

/// Menyu bandi — tanlanganda **pill** (urg'u rangida to'ldirilgan yumaloq blok).
class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = danger ? scheme.error : scheme.primary;
    final active = selected && !danger;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: active || danger ? accent : scheme.onSurface.withValues(alpha: 0.75),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active || danger ? accent : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
