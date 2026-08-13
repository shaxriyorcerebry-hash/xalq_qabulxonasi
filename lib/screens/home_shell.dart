import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../data/app_data.dart';
import '../widgets/common.dart';
import '../widgets/custom_3d_drawer.dart';
import 'ai/ai_chat_screen.dart';
import 'ai/ai_visuals.dart';
import 'drawer_menu.dart';
import 'home/dashboard_screen.dart';
import 'queue/queue_status_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  /// AI tabining indeksi — header/bottom bar shu tabda «boshqa interfeys»ga
  /// aylanadi.
  static const int _aiTab = 2;

  int _index = 0;
  // Tab almashganda sahifa **yo'nalishli** suriladi (chapga/o'ngga) — faqat
  // bottom bar orqali (swipe o'chirilgan).
  final PageController _pageController = PageController();

  /// AI rejimidagi neon effektlar soati (header nuri va nishoni).
  /// Faqat AI tabi ochiq bo'lganda yuradi — qolgan tablarda kadr sarflamaydi.
  /// `AiSceneClock` o'ralmaydi, shuning uchun nishon aylanishi sakramaydi.
  late final AiSceneClock _neon = AiSceneClock(this);

  @override
  void dispose() {
    _pageController.dispose();
    _neon.dispose();
    super.dispose();
  }

  void _goToTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    _syncNeon(i);
    _pageController.animateToPage(
      i,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  void _syncNeon(int i) => i == _aiTab ? _neon.start() : _neon.stop();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;

    // ⚠️ Online «navbat olish» (chek berish) oqimi olib tashlandi (2026-08-04):
    // fuqaro chekni **kioskда** oladi. «Navbat holati» tabi qoladi — jonli
    // tablo + qayerdan navbat olish haqida ogohlantiruvchi karta.
    // Murojaatlar — «Asosiy» ekrandagi karta orqali ochiladi.
    final tabs = [
      DashboardScreen(onGoToTab: _goToTab),
      // `active` — QR yorqinligi/polling faqat shu tab ochiq bo'lganda.
      QueueStatusScreen(active: _index == 1),
      // `active` — kirish animatsiyasi va sahna soatlari faqat shu tabda.
      AiChatScreen(active: _index == _aiTab),
    ];

    // Sahifa 3D drawer ichida: menyu o'ngda ostida, sahifa ustida —
    // ochilganda kichrayib, chapga surilib, qiyalanadi.
    return Custom3DDrawer(
      menu: const DrawerMenu(),
      child: Scaffold(
      extendBody: true, // suzuvchi bottom bar orqasidan kontent ko'rinsin
      // Header AI tabiga o'tishда **morflanadi**: oq rasmiy panel chuqur
      // neon HUD'ga aylanadi (sahifa bilan bir vaqtda, PageView surilishiga
      // bog'langan holda).
      appBar: _ShellHeader(
        controller: _pageController,
        fallbackIndex: _index,
        neon: _neon,
        aiTitle: t.aiTitle,
        menuTooltip: t.menu,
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
            onPageChanged: (i) {
              setState(() => _index = i);
              _syncNeon(i);
            },
            children: [for (final tab in tabs) _KeepAlive(child: tab)],
          ),
        ],
      ),
      bottomNavigationBar: _CreativeBottomBar(
        controller: _pageController,
        index: _index,
        onSelect: _goToTab,
        items: [
          _NavItem(Icons.home_outlined, Icons.home_rounded, t.navHome),
          _NavItem(Icons.monitor_heart_outlined, Icons.monitor_heart, t.navQueueStatus),
          _NavItem(Icons.blur_on_outlined, Icons.blur_on, t.navAi),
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
/// (AI tabi o'z **qorong'i sahnasi** bilan buni to'liq yopadi.)
class _MainTabsPattern extends StatelessWidget {
  const _MainTabsPattern();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          // ⚡ `Opacity` widget'i o'rniga `Image.opacity`: birinchisi har
          // kadrda **offscreen qatlam** (saveLayer) ochadi, ikkinchisi esa
          // shaffoflikni chizishning o'zida qo'llaydi.
          // `cacheWidth` — 790 KB lik naqsh to'liq o'lchamda emas, ekranga
          // yetarli o'lchamda dekodlanadi (xotira va dekod vaqti bir necha
          // barobar kamayadi).
          child: Image.asset(
            'naqsh',
            key: const ValueKey('main-tabs-pattern'),
            opacity: const AlwaysStoppedAnimation(0.1),
            cacheWidth: 720,
            filterQuality: FilterQuality.low,
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
        ),
      ),
    );
  }
}

// ── Morflanuvchi header ──────────────────────────────────────────────
/// Bitta AppBar ikki qiyofada: oddiy tablarda — oq rasmiy panel, AI tabida —
/// chuqur neon HUD (panjara, skaner nuri, aylanuvchi yadro nishoni).
///
/// Morf **PageView surilishiga** bog'langan: sahifa surilar ekan, header ham
/// shu sur'atda o'zgaradi — ikki alohida animatsiya bir-biridan qolmaydi.
/// AppBar balandligi o'zgarmaydi, shuning uchun layout sakramaydi.
class _ShellHeader extends StatelessWidget implements PreferredSizeWidget {
  const _ShellHeader({
    required this.controller,
    required this.fallbackIndex,
    required this.neon,
    required this.aiTitle,
    required this.menuTooltip,
  });

  final PageController controller;
  final int fallbackIndex;
  final AiSceneClock neon;
  final String aiTitle;
  final String menuTooltip;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  /// 0 — oddiy header, 1 — to'liq AI rejimi.
  double get _ai {
    if (!controller.hasClients || !controller.position.haveDimensions) {
      return fallbackIndex == 2 ? 1 : 0;
    }
    return ((controller.page ?? fallbackIndex.toDouble()) - 1.0).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // ⚡ Faqat `controller` ga quloq solinadi. Neon soati bu yerga qo'shilsa
    // AppBar (va ikkala sarlavha varianti) **har kadrda** qayta qurilardi;
    // `AiHeaderSkin`/`AiHeaderMark` esa o'zlari soatga ulangan va faqat
    // o'z `RepaintBoundary` lari ichida qayta chiziladi.
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final v = Curves.easeInOut.transform(_ai);
        final fg = Color.lerp(scheme.onSurface, AiPalette.ink, v)!;
        // AI rejimida burchaklar to'g'rilanadi: rasmiy header yumshoq
        // yumaloq, HUD esa keskin. Yumaloq qolsa — chekkalarда ochiq
        // scaffold foni "tishlab" ko'rinardi.
        final radius = 22.0 * (1 - v);

        return AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 64,
          titleSpacing: 16,
          backgroundColor: Color.lerp(scheme.surface, AiPalette.abyss, v),
          foregroundColor: fg,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          scrolledUnderElevation: 4,
          shadowColor: Color.lerp(
            Colors.black.withValues(alpha: 0.22),
            AiPalette.neon.withValues(alpha: 0.30),
            v,
          ),
          // Pastki qirralari yumaloq — soya ham shu shakl bo'ylab tushadi.
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
          ),
          flexibleSpace: v <= 0.003
              ? null
              : Opacity(opacity: v, child: AiHeaderSkin(clock: neon, radius: radius)),
          title: _MorphTitle(v: v, neon: neon, aiTitle: aiTitle, scheme: scheme),
          actions: [
            // Ikonka gamburger ↔ yopish orasida drawer animatsiyasi bilan
            // birga o'zgaradi (bir xil controller boshqaradi).
            Builder(
              builder: (ctx) {
                final drawer = Custom3DDrawer.of(ctx);
                return IconButton(
                  tooltip: menuTooltip,
                  onPressed: drawer.toggle,
                  // AI rejimida tugma neon halqa ichiga oladi.
                  style: IconButton.styleFrom(
                    backgroundColor: AiPalette.neon.withValues(alpha: 0.10 * v),
                    side: v <= 0.003
                        ? BorderSide.none
                        : BorderSide(color: AiPalette.neon.withValues(alpha: 0.45 * v)),
                  ),
                  icon: AnimatedIcon(
                    icon: AnimatedIcons.menu_close,
                    progress: drawer.animation,
                    color: Color.lerp(scheme.onSurface, AiPalette.neon, v),
                  ),
                );
              },
            ),
            const SizedBox(width: 4),
          ],
        );
      },
    );
  }
}

/// Header sarlavhasi ikki qiyofa orasida 3D ag'darilib almashadi.
class _MorphTitle extends StatelessWidget {
  const _MorphTitle({required this.v, required this.neon, required this.aiTitle, required this.scheme});

  final double v;
  final AiSceneClock neon;
  final String aiTitle;
  final ColorScheme scheme;

  Widget _face(double opacity, double angle, Widget child) {
    if (opacity <= 0.003) return const SizedBox.shrink();
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0016)
      ..rotateX(angle);
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform(transform: m, alignment: Alignment.center, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final normal = Row(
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
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.15,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final ai = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AiHeaderMark(clock: neon, size: 38),
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                aiTitle.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  letterSpacing: 2.4,
                  color: AiPalette.ink,
                  shadows: [Shadow(color: AiPalette.neon, blurRadius: 16)],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        _face((1 - v * 1.9).clamp(0.0, 1.0), v * 1.15, normal),
        _face(((v - 0.45) * 1.9).clamp(0.0, 1.0), -(1 - v) * 1.15, ai),
      ],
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

/// Bar ham header bilan birga AI rejimiga o'tadi — oq panel qorong'i
/// shishaga, brend gradienti neon nurga aylanadi.
class _CreativeBottomBar extends StatelessWidget {
  final PageController controller;
  final int index;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  const _CreativeBottomBar({
    required this.controller,
    required this.index,
    required this.onSelect,
    required this.items,
  });

  double get _ai {
    if (!controller.hasClients || !controller.position.haveDimensions) {
      return index == 2 ? 1 : 0;
    }
    return ((controller.page ?? index.toDouble()) - 1.0).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      // Bar animatsiyalari atrofdagi UI'ni qayta chizdirmasligi uchun alohida layer
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final v = Curves.easeInOut.transform(_ai);
            final onIdle = Color.lerp(
              scheme.onSurface.withValues(alpha: 0.55),
              AiPalette.inkDim.withValues(alpha: 0.75),
              v,
            )!;
            final onActive = Color.lerp(Colors.white, const Color(0xFF03121F), v)!;
            final pill = [
              Color.lerp(AppGradients.brand[0], AiPalette.neonDeep, v)!,
              Color.lerp(AppGradients.brand[1], AiPalette.neon, v)!,
            ];

            return Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Color.lerp(scheme.surfaceContainerLow, AiPalette.deep, v),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AiPalette.neon.withValues(alpha: 0.30 * v)),
                boxShadow: [
                  BoxShadow(
                    color: Color.lerp(
                      AppColors.navy.withValues(alpha: 0.10),
                      AiPalette.neon.withValues(alpha: 0.22),
                      v,
                    )!,
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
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
                            colors: selected ? pill : const [Colors.transparent, Colors.transparent],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Color.lerp(
                                AppColors.navy.withValues(alpha: selected ? 0.32 : 0),
                                AiPalette.neon.withValues(alpha: selected ? 0.45 : 0),
                                v,
                              )!,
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
                              child: Icon(
                                selected ? it.activeIcon : it.icon,
                                size: 22,
                                color: selected ? onActive : onIdle,
                              ),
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
                                color: selected ? onActive : onIdle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          },
        ),
      ),
    );
  }
}
