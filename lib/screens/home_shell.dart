import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../data/app_data.dart';
import '../widgets/common.dart';
import '../widgets/custom_3d_drawer.dart';
import 'ai_chat_screen.dart';
import 'drawer_menu.dart';
import 'home/dashboard_screen.dart';
import 'queue/queue_status_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Tab almashganda sahifa **yo'nalishli** suriladi (chapga/o'ngga) — faqat
  // bottom bar orqali (swipe o'chirilgan).
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    _pageController.animateToPage(
      i,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    // ⚠️ Online «navbat olish» (chek berish) oqimi olib tashlandi (2026-08-04):
    // fuqaro chekni **kioskда** oladi. «Navbat holati» tabi qoladi — jonli
    // tablo + qayerdan navbat olish haqida ogohlantiruvchi karta.
    // Murojaatlar — «Asosiy» ekrandagi karta orqali ochiladi.
    final tabs = [
      DashboardScreen(onGoToTab: _goToTab),
      // `active` — QR yorqinligi/polling faqat shu tab ochiq bo'lganda.
      QueueStatusScreen(active: _index == 1),
      const AiChatScreen(),
    ];

    // Sahifa 3D drawer ichida: menyu o'ngda ostida, sahifa ustida —
    // ochilganda kichrayib, chapga surilib, qiyalanadi.
    return Custom3DDrawer(
      menu: const DrawerMenu(),
      child: Scaffold(
      extendBody: true, // suzuvchi bottom bar orqasidan kontent ko'rinsin
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 64,
        titleSpacing: 16,
        // Header ajralib tursin: oq/surface fon + yumshoq soya (scaffold foni ochroq).
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        scrolledUnderElevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        // Pastki qirralari yumaloq — soya ham shu shakl bo'ylab tushadi.
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(size: 38),
            const SizedBox(width: 11),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Xalq qabulxonasi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, height: 1.1, letterSpacing: 0.2),
                  ),
                  Text(
                    // Hududiy nom — banner tab'idan header'ga ko'chirildi.
                    AppConfig.orgShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, height: 1.15, color: scheme.onSurface.withValues(alpha: 0.55), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Ikonka gamburger ↔ yopish orasida drawer animatsiyasi bilan
          // birga o'zgaradi (bir xil controller boshqaradi).
          Builder(
            builder: (ctx) {
              final drawer = Custom3DDrawer.of(ctx);
              return IconButton(
                tooltip: t.menu,
                onPressed: drawer.toggle,
                icon: AnimatedIcon(
                  icon: AnimatedIcons.menu_close,
                  progress: drawer.animation,
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      // Tab almashganda sahifa yo'nalishli suriladi; holat saqlanadi
      // (`_KeepAlive` — barcha tablar tirik qoladi).
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _MainTabsPattern(),
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(), // faqat bottom bar
            onPageChanged: (i) => setState(() => _index = i),
            children: [for (final tab in tabs) _KeepAlive(child: tab)],
          ),
        ],
      ),
      bottomNavigationBar: _CreativeBottomBar(
        index: _index,
        onSelect: _goToTab,
        items: [
          _NavItem(Icons.home_outlined, Icons.home_rounded, t.navHome),
          _NavItem(Icons.monitor_heart_outlined, Icons.monitor_heart, t.navQueueStatus),
          _NavItem(Icons.smart_toy_outlined, Icons.smart_toy, t.navAi),
        ],
      ),
      ),
    );
  }
}

/// PageView sahifasini **tirik saqlaydi** — tab almashganda ekran holati
/// (scroll, polling, AI sessiya) yo'qolmaydi.
class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Bottom bar'dagi barcha ekranlar uchun umumiy dekorativ naqsh foni.
/// Bitta layer ishlatilgani uchun tab almashganda rasm qayta yaratilmaydi.
class _MainTabsPattern extends StatelessWidget {
  const _MainTabsPattern();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Opacity(
            key: const ValueKey('main-tabs-pattern-opacity'),
            opacity: 0.1,
            child: Image.asset(
              'naqsh',
              key: const ValueKey('main-tabs-pattern'),
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Kreativ suzuvchi bottom bar (tanlangan element — to'ldirilgan pill) ──
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

class _CreativeBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  const _CreativeBottomBar({required this.index, required this.onSelect, required this.items});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      // Bar animatsiyalari atrofdagi UI'ni qayta chizdirmasligi uchun alohida layer
      child: RepaintBoundary(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: AppColors.navy.withValues(alpha: 0.10), blurRadius: 22, offset: const Offset(0, 8)),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final it = items[i];
              final selected = index == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      // ⚠️ Gradient va soya **doim** beriladi, faqat shaffofga
                      // o'tadi. `null` ga o'tkazilsa `BoxDecoration.lerp` ni
                      // to'g'ri interpolatsiya qila olmaydi va tab almashganda
                      // eski tabda xira kulrang dog' qolib ketardi.
                      gradient: LinearGradient(
                        colors: selected
                            ? AppGradients.brand
                            : const [Colors.transparent, Colors.transparent],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: selected ? 0.32 : 0),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Tanlangan ikonka yumshoq kattalashadi
                        AnimatedScale(
                          scale: selected ? 1.0 : 0.9,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: Icon(selected ? it.activeIcon : it.icon, size: 22, color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.5)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          it.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
