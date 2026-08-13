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
      if (!app.isGuest)
        (Icons.person_outline, t.profileTitle, const ProfileScreen()),
      (
        Icons.travel_explore_outlined,
        t.drawerStatusCheck,
        const StatusCheckScreen(),
      ),
      (
        Icons.help_outline,
        t.drawerFaq,
        const InfoPageScreen(page: InfoPage.faq),
      ),
      (
        Icons.place_outlined,
        t.drawerContact,
        const InfoPageScreen(page: InfoPage.contact),
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // Amal tugmalari bilan bitta manbadan (`AppGradients.action`).
          colors: AppGradients.action,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: _DrawerBackdrop()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  child: _Frost(
                    radius: 24,
                    child: Container(
                    key: const ValueKey('drawer-profile-card'),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.18),
                          Colors.white.withValues(alpha: 0.07),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navyDeep.withValues(alpha: 0.22),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.10),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.48),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ProfileAvatar(
                                    path: app.avatarPath,
                                    size: 50,
                                    name: app.userName,
                                    onDark: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Doira yonida: familiya (tepada) + ism (pastda).
                                Expanded(child: _NameStack(fullName: app.userName ?? t.guestBtn)),
                              ],
                            ),
                          ),
                          // «Fuqaro» — kartaning tepasiga yopishgan tab (o'ngда).
                          Positioned(
                            top: 0,
                            right: 16,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
                              decoration: const BoxDecoration(
                                color: Color(0x26FFFFFF),
                                borderRadius: BorderRadius.only(
                                  bottomLeft: Radius.circular(12),
                                  bottomRight: Radius.circular(12),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_user_outlined, size: 11, color: Colors.white.withValues(alpha: 0.86)),
                                  const SizedBox(width: 5),
                                  Text(
                                    app.isGuest ? t.guestBtn : t.citizen,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.9)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                    children: [
                      _Frost(
                        radius: 22,
                        child: Container(
                        key: const ValueKey('drawer-navigation-card'),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.065),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          children: [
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
                          ],
                        ),
                      ),
                      ),
                      const SizedBox(height: 12),
                      _Frost(
                        radius: 22,
                        child: Container(
                        key: const ValueKey('drawer-settings-card'),
                        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: Column(
                          children: [
                            _ControlRow(
                              icon: Icons.language_rounded,
                              label: t.language,
                              trailing: const LanguageSwitch(
                                compact: true,
                                onDark: true,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Divider(
                                height: 1,
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                            _ControlRow(
                              icon: app.isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              label: t.darkMode,
                              trailing: Switch(
                                value: app.isDark,
                                onChanged: app.setDark,
                                activeThumbColor: AppColors.navy,
                                activeTrackColor: Colors.white,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                trackOutlineColor: WidgetStatePropertyAll(
                                  Colors.white.withValues(alpha: 0.22),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                  child: _MenuTile(
                    key: const ValueKey('drawer-logout'),
                    icon: Icons.logout_rounded,
                    label: t.logout,
                    danger: true,
                    onTap: () => _confirmLogout(context),
                  ),
                ),
              ],
            ),
          ),
        ],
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.cancel),
          ),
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
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final active = selected && !danger;
    final color = danger ? const Color(0xFFFFB7B7) : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            decoration: BoxDecoration(
              color: danger
                  ? const Color(0xFFFF6B6B).withValues(alpha: 0.10)
                  : active
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white
                        : color.withValues(alpha: danger ? 0.10 : 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: active
                        ? AppColors.navy
                        : color.withValues(alpha: danger ? 1 : 0.88),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: color.withValues(
                        alpha: active || danger ? 1 : 0.9,
                      ),
                    ),
                  ),
                ),
                if (!danger)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.34),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;

  const _ControlRow({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 18,
              color: Colors.white.withValues(alpha: 0.90),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
          ),
          const SizedBox(width: 6),
          trailing,
        ],
      ),
    );
  }
}

/// Kartani yumaloq qirralarга qirqadi.
///
/// ⚠️ Ilgari bu yerda `BackdropFilter` (frosted glass) bor edi — drawer'da
/// uchta karta, ya'ni har kadrda **uchta offscreen blur**. Ochilish
/// animatsiyasi sezilarli sekinlashardi. Orqada esa faqat silliq gradient
/// turadi: uni xiralashtirishning ko'zga ko'rinadigan foydasi yo'q edi,
/// shuning uchun blur olib tashlandi (ranglar va chegaralar o'zgarmagan).
class _Frost extends StatelessWidget {
  final double radius;
  final Widget child;
  const _Frost({required this.radius, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: child,
    );
  }
}

/// Ism-familiyani ustma-ust ko'rsatadi: familiya (tepada, yirikroq) + ism.
class _NameStack extends StatelessWidget {
  final String fullName;
  const _NameStack({required this.fullName});

  @override
  Widget build(BuildContext context) {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final surname = parts.isNotEmpty ? parts.first : fullName;
    final given = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          surname,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, height: 1.15, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        if (given.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            given,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, height: 1.15, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.9)),
          ),
        ],
      ],
    );
  }
}

class _DrawerBackdrop extends StatelessWidget {
  const _DrawerBackdrop();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -85,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.045),
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            left: -110,
            child: Transform.rotate(
              angle: -0.24,
              child: Container(
                width: 310,
                height: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(60),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.055),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
