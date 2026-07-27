import 'dart:math' as math;

import 'package:flutter/material.dart';

/// **O'ng tomondan ochiladigan 3D perspektivali drawer.**
///
/// `Scaffold.endDrawer` ishlatilmaydi. O'rniga [Stack]: menyu **ostida** o'ngda
/// turadi, sahifa esa **ustida** — ochilganda u kichrayib, chapga suriladi va
/// yengil 3D burchak bilan qiyalanadi (kartaga o'xshab).
///
/// ## Matritsa matematikasi (qiymatlarni shu yerdan sozlang)
///
/// ```dart
/// Matrix4.identity()
///   ..setEntry(3, 2, _perspective)  // 1) PERSPEKTIVA
///   ..translate(-slide)             // 2) chapga siljish
///   ..rotateY(angle)                // 3) Y o'qi atrofida burilish
///   ..scale(scale)                  // 4) kichrayish
/// ```
///
/// • **`setEntry(3, 2, 0.001)`** — 4×4 matritsaning perspektiva katagi.
///   Bu bo'lmasa `rotateY` shunchaki gorizontal siqilish bo'lib ko'rinadi
///   (chuqurlik sezilmaydi). Qiymat qancha katta bo'lsa — perspektiva shuncha
///   kuchli: `0.0005` = juda yumshoq, `0.002` = keskin "burchakdan" ko'rinish.
///
/// • **`rotateY(angle)`** + `alignment: Alignment.centerRight` — burilish o'qi
///   kartaning **o'ng qirrasidan** o'tadi. Shuning uchun o'ng qirra joyida
///   qoladi, chap qirra esa ekran ichiga "kirib" ketadi. Musbat burchak =
///   chap tomon uzoqlashadi. `alignment` ni `center` qilsangiz karta o'z
///   markazi atrofida buriladi (butunlay boshqa taassurot).
///
/// • **Amallar tartibi muhim.** Matritsada oxirgi yozilgan amal nuqtaga
///   **birinchi** ta'sir qiladi: avval `scale` (karta kichrayadi), keyin
///   `rotateY` (qiyalanadi), keyin `translate` (chapga suriladi).
///
/// Sozlash uchun asosiy konstantalar: [_maxScaleDown], [_maxTilt],
/// [_perspective], [_maxRadius], [_slideFactor].
class Custom3DDrawer extends StatefulWidget {
  /// O'ngda, sahifa **ostida** turadigan menyu.
  final Widget menu;

  /// Ustki qatlam — sahifaning o'zi (odatda `Scaffold`).
  final Widget child;

  /// Ochilish/yopilish davomiyligi.
  final Duration duration;

  const Custom3DDrawer({
    super.key,
    required this.menu,
    required this.child,
    this.duration = const Duration(milliseconds: 350),
  });

  /// Ichkaridagi istalgan widget drawer'ni boshqarishi uchun:
  /// `Custom3DDrawer.of(context).toggle()`.
  static Custom3DDrawerState of(BuildContext context) {
    final state = context.findAncestorStateOfType<Custom3DDrawerState>();
    assert(state != null, 'Custom3DDrawer topilmadi — widget daraxtida yuqorida bo\'lishi kerak.');
    return state!;
  }

  /// Xuddi shu, lekin topilmasa `null` (ixtiyoriy ishlatish uchun).
  static Custom3DDrawerState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<Custom3DDrawerState>();

  @override
  State<Custom3DDrawer> createState() => Custom3DDrawerState();
}

class Custom3DDrawerState extends State<Custom3DDrawer> with SingleTickerProviderStateMixin {
  // ── Sozlanadigan qiymatlar ────────────────────────────────────────
  /// Sahifa qanchagacha kichrayadi: 1.0 → (1 − shu qiymat) = 0.82.
  static const double _maxScaleDown = 0.18;

  /// 3D qiyalik burchagi (radian). 0.14 rad ≈ 8°.
  static const double _maxTilt = 0.14;

  /// Perspektiva kuchi (matritsaning (3,2) katagi).
  static const double _perspective = 0.001;

  /// Ochiq holatdagi burchak radiusi.
  static const double _maxRadius = 24;

  /// Siljish masofasi ekran kengligining shuncha ulushi (≈265 px, 375 px'li
  /// ekranda ~0.72). Menyu paneli kengligi ham shunga teng.
  static const double _slideFactor = 0.72;

  /// Siljish uchun yuqori chegara (planshetda haddan tashqari ochilmasin).
  static const double _maxSlidePx = 320;

  /// Chetdan sudrash uchun sezgir zona kengligi.
  static const double _edgeWidth = 22;

  /// Otib yuborish (fling) chegarasi — px/s.
  static const double _flingVelocity = 365;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  /// Tashqarida ishlatish uchun (masalan `AnimatedIcon`).
  Animation<double> get animation => _controller;

  /// Menyu panelining kengligi — drawer'dan ochiladigan ekran shu
  /// to'rtburchakdan kengayib chiqadi ([drawerExpandRoute]).
  double get panelWidth => _slideFor(MediaQuery.sizeOf(context).width);

  bool get isOpen => _controller.value > 0.5;
  bool _canDrag = false;

  double _slideFor(double width) => math.min(width * _slideFactor, _maxSlidePx);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ── Boshqaruv ─────────────────────────────────────────────────────
  void open() => _controller.forward();
  void close() => _controller.reverse();
  void toggle() => isOpen ? close() : open();

  // ── Sudrash (drag) ────────────────────────────────────────────────
  void _onDragStart(DragStartDetails d, {required bool fromEdge}) {
    // Yopiq holatda — faqat o'ng chetdan; ochiq holatda — kartaning istalgan
    // joyidan sudrab yopish mumkin.
    _canDrag = fromEdge ? _controller.isDismissed : !_controller.isDismissed;
  }

  void _onDragUpdate(DragUpdateDetails d, double width) {
    if (!_canDrag) return;
    // Chapga sudrash (delta manfiy) → ochiladi (qiymat oshadi).
    _controller.value -= (d.primaryDelta ?? 0) / _slideFor(width);
  }

  void _onDragEnd(DragEndDetails d, double width) {
    if (!_canDrag) return;
    _canDrag = false;
    if (_controller.isDismissed || _controller.isCompleted) return;

    final vx = d.velocity.pixelsPerSecond.dx;
    if (vx.abs() >= _flingVelocity) {
      // Chapga otish (vx < 0) → ochiladi, o'ngga otish → yopiladi.
      _controller.fling(velocity: -vx / _slideFor(width));
    } else {
      // Sekin qo'yib yuborilsa — yaqin chekkaga tortiladi.
      _controller.value < 0.5 ? close() : open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final slide = _slideFor(size.width);
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      // Ochiq bo'lsa "orqaga" tugmasi avval drawer'ni yopadi.
      canPop: !isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isOpen) close();
      },
      child: Material(
        color: scheme.surfaceContainerLow,
        child: Stack(
          children: [
            // ── 1. Menyu (ostida, o'ngda) — yengil parallaks ──
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: slide,
              child: AnimatedBuilder(
                animation: _controller,
                // `child` qayta qurilmaydi — faqat transform/opacity qatlami.
                child: widget.menu,
                builder: (context, child) {
                  final v = _controller.value;
                  if (v == 0) return const SizedBox.shrink(); // yopiqda chizilmaydi
                  return Opacity(
                    opacity: 0.6 + 0.4 * v,
                    child: Transform.translate(
                      offset: Offset(40 * (1 - v), 0),
                      child: child,
                    ),
                  );
                },
              ),
            ),

            // ── 2. Sahifa (ustida) — kichrayadi, suriladi, qiyalanadi ──
            AnimatedBuilder(
              animation: _controller,
              child: widget.child,
              builder: (context, child) {
                final v = _controller.value;
                final scale = 1 - _maxScaleDown * v;
                final angle = _maxTilt * v;
                final radius = _maxRadius * v;

                return Transform(
                  // Burilish o'qi — kartaning o'ng qirrasi.
                  alignment: Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, _perspective) // perspektiva
                    ..translateByDouble(-slide * v, 0, 0, 1) // chapga siljish
                    ..rotateY(angle) // 3D qiyalik
                    ..scaleByDouble(scale, scale, 1, 1), // kichrayish
                  child: _CardShell(
                    radius: radius,
                    elevationT: v,
                    onTapWhenOpen: close,
                    onDragStart: (d) => _onDragStart(d, fromEdge: false),
                    onDragUpdate: (d) => _onDragUpdate(d, size.width),
                    onDragEnd: (d) => _onDragEnd(d, size.width),
                    child: child!,
                  ),
                );
              },
            ),

            // ── 3. O'ng chet — sudrab ochish zonasi (faqat yopiq holatda) ──
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                if (!_controller.isDismissed) return const SizedBox.shrink();
                return Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: _edgeWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: (d) => _onDragStart(d, fromEdge: true),
                    onHorizontalDragUpdate: (d) => _onDragUpdate(d, size.width),
                    onHorizontalDragEnd: (d) => _onDragEnd(d, size.width),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Sahifani "karta"ga aylantiruvchi qobiq: burchak radiusi, soya va ochiq
/// holatda kontentni **bloklovchi** (bosilsa yopadigan) qatlam.
class _CardShell extends StatelessWidget {
  final double radius;

  /// 0 → 1: soya va qorayish kuchi.
  final double elevationT;
  final VoidCallback onTapWhenOpen;
  final GestureDragStartCallback onDragStart;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;
  final Widget child;

  const _CardShell({
    required this.radius,
    required this.elevationT,
    required this.onTapWhenOpen,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final open = elevationT > 0.02;
    final border = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: border,
        boxShadow: open
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35 * elevationT),
                  blurRadius: 50,
                  offset: const Offset(-8, 0),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: border,
        child: Stack(
          children: [
            // Ochiq holatda sahifa bilan ishlab bo'lmaydi.
            IgnorePointer(ignoring: open, child: child),
            if (open)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapWhenOpen,
                  onHorizontalDragStart: onDragStart,
                  onHorizontalDragUpdate: onDragUpdate,
                  onHorizontalDragEnd: onDragEnd,
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.18 * elevationT),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Drawer menyusidan ekran ochish uchun **kengayuvchi** o'tish.
///
/// Yangi sahifa drawer panelining to'rtburchagidan (o'ngdagi tor ustun)
/// boshlanib, butun ekranga yoyiladi. Orqaga qaytilganda xuddi shu
/// animatsiya **teskari** ijro etiladi va ochiq drawer qayta ko'rinadi.
///
/// ⚡ Sahifa har doim **to'liq o'lchamda** joylashtiriladi — animatsiya faqat
/// **kesish (clip)** orqali qilinadi. Shuning uchun matn qayta joylashmaydi
/// va o'tish 60fps'da silliq ketadi.
PageRouteBuilder<T> drawerExpandRoute<T>({
  required Widget page,
  required double panelWidth,
  Duration duration = const Duration(milliseconds: 380),
}) {
  return PageRouteBuilder<T>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    // Ostidagi drawer o'tish davomida ko'rinib tursin.
    opaque: false,
    barrierColor: Colors.transparent,
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, child) {
          final t = curved.value;
          return ClipRRect(
            clipper: _ExpandClipper(t: t, panelWidth: panelWidth),
            child: Opacity(opacity: (0.35 + 0.65 * t).clamp(0.0, 1.0), child: child),
          );
        },
      );
    },
  );
}

/// Kesish to'rtburchagi: `t = 0` da o'ngdagi panel, `t = 1` da butun ekran.
/// Chap qirralar `t` bilan birga to'g'rilanadi (24 → 0).
class _ExpandClipper extends CustomClipper<RRect> {
  final double t;
  final double panelWidth;
  const _ExpandClipper({required this.t, required this.panelWidth});

  @override
  RRect getClip(Size size) {
    final left = (size.width - panelWidth) * (1 - t);
    final radius = Radius.circular(24 * (1 - t));
    return RRect.fromLTRBAndCorners(
      left,
      0,
      size.width,
      size.height,
      topLeft: radius,
      bottomLeft: radius,
    );
  }

  @override
  bool shouldReclip(_ExpandClipper old) => old.t != t || old.panelWidth != panelWidth;
}
