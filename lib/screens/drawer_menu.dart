import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/custom_3d_drawer.dart';
import 'info/info_pages.dart';
import 'profile/profile_screen.dart';
import 'status_check/status_check_screen.dart';

/// 3D drawer ichidagi menyu — sahifa **ostida** turadi.
///
/// Foni bosh ekrandagi salom banneri bilan **bir xil** brend ko'k gradienti:
/// menyu ochilganda ilova yagona matoning davomi bo'lib ko'rinadi.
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
  /// `-1` — hech biri tanlanmagan (drawer ochilgandagi holat): profil
  /// bandi o'z-o'zidan «tanlangan» bo'lib turmasligi kerak.
  int _selected = -1;

  /// Bo'limni ochadi: drawer yopiladi va ekran odatdagi sahifa o'tishi bilan
  /// ochiladi. (Ilgari menyu paneli butun ekranga kengayardi — o'tish
  /// yarim shaffof bo'lgani uchun oldingi sahifadan "arvoh" qolardi.)
  void _go(BuildContext context, Widget screen) {
    Custom3DDrawer.of(context).close();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;

    // Bo'limlar: (ikonka, nom, ochiladigan ekran)
    final items = <(IconData, String, Widget)>[
      if (!app.isGuest) (Icons.person_outline, t.profileTitle, const ProfileScreen()),
      (Icons.travel_explore_outlined, t.drawerStatusCheck, const StatusCheckScreen()),
      (Icons.help_outline, t.drawerFaq, const InfoPageScreen(page: InfoPage.faq)),
      (Icons.place_outlined, t.drawerContact, const InfoPageScreen(page: InfoPage.contact)),
    ];

    return DecoratedBox(
      // Bosh ekrandagi salom banneri bilan bir xil gradient.
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppGradients.brand,
        ),
      ),
      child: SafeArea(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Profil sarlavhasi — alohida **header** bloki: foni
              // yorug'roq va pastida ajratgich, shuning uchun menyu
              // bandlaridan aniq ajralib turadi.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  border: Border(
                    bottom: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 1.5),
                      ),
                      child: ProfileAvatar(path: app.avatarPath, size: 50, name: app.userName, onDark: true),
                    ),
                    const SizedBox(width: 13),
                    // Faqat ism — hujjat raqami maxfiy, u faqat profil ekranida ko'rinadi.
                    Expanded(
                      child: Text(
                        app.userName ?? t.guestBtn,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bo'limlar ──
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  children: [
                    // Bandlar darhol ko'rinadi: drawer paneli o'zi surilib
                    // ochiladi, ustiga yana bir kirish animatsiyasi qo'yilsa
                    // bandlar birinchi ochilishda ko'rinmay qolardi.
                    for (var i = 0; i < items.length; i++)
                      _MenuTile(
                        icon: items[i].$1,
                        label: items[i].$2,
                        selected: _selected == i,
                        onTap: () {
                          setState(() => _selected = i);
                          _go(context, items[i].$3);
                        },
                      ),

                    const SizedBox(height: 10),
                    Divider(color: Colors.white.withValues(alpha: 0.18), height: 20),

                    // ── Til ──
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                      child: Row(
                        children: [
                          Icon(Icons.language, size: 21, color: Colors.white.withValues(alpha: 0.85)),
                          const SizedBox(width: 14),
                          Text(
                            t.language,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white),
                          ),
                          const Spacer(),
                          const LanguageSwitch(compact: true, onDark: true),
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
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              t.darkMode,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white),
                            ),
                          ),
                          Switch(
                            value: app.isDark,
                            onChanged: app.setDark,
                            // To'q ko'k fonda ko'rinishi uchun oq uslub.
                            activeThumbColor: Colors.white,
                            activeTrackColor: Colors.white.withValues(alpha: 0.45),
                            inactiveThumbColor: Colors.white.withValues(alpha: 0.85),
                            inactiveTrackColor: Colors.white.withValues(alpha: 0.18),
                            trackOutlineColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.35)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Pastga mahkamlangan «Chiqish» ──
              Divider(color: Colors.white.withValues(alpha: 0.18), height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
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
    await Future.delayed(const Duration(milliseconds: 240));
    app.logout();
  }
}

/// Menyu bandi — tanlanganda **pill** (oq shaffof to'ldirilgan yumaloq blok).
/// Drawer foni to'q ko'k bo'lgani uchun matn va ikonka oq.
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
    final active = selected && !danger;
    // Chiqish — och qizil; qolganlari oq (to'q ko'k fonda).
    final color = danger ? const Color(0xFFFF9E9E) : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: active ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(icon, size: 21, color: color.withValues(alpha: active || danger ? 1 : 0.85)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: color.withValues(alpha: active || danger ? 1 : 0.9),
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
