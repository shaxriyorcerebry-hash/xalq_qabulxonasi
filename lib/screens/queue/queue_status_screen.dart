import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/config.dart';
import '../../core/l10n.dart';
import '../../core/qr_brightness.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/fx.dart';
import '../../widgets/status_meta.dart';

class QueueStatusScreen extends StatefulWidget {
  /// Tab hozir ekranda ko'rinyaptimi (HomeShell beradi) — QR yorqinligi
  /// faqat shu tab ochiq bo'lganda ko'tariladi (ADR-020).
  final bool active;
  const QueueStatusScreen({super.key, this.active = false});

  @override
  State<QueueStatusScreen> createState() => _QueueStatusScreenState();
}

class _QueueStatusScreenState extends State<QueueStatusScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _api = QueueApi();
  Timer? _timer;
  late final AnimationController _pulse;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    // Polling **va** puls animatsiyasi faqat tab ochiq bo'lganda — boshqa
    // tab'da bekorga tarmoq/batareya/kadr sarflanmaydi (barcha tab'lar
    // `_KeepAlive` ichida tirik qoladi).
    if (widget.active) {
      _pulse.repeat(reverse: true);
      _startPolling();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulse.dispose();
    QrBrightness.restore();
    super.dispose();
  }

  /// ADR-020 — tab faol va talon QR ko'rinayotganda yorqinlik maksimal.
  void _syncBrightness() {
    final ticket = context.read<AppState>().myTicket;
    final showQr = widget.active &&
        ticket != null &&
        ticket.status != TicketStatus.completed &&
        ticket.status != TicketStatus.cancelled &&
        ticket.status != TicketStatus.skipped;
    if (showQr) {
      QrBrightness.boost();
    } else {
      QrBrightness.restore();
    }
  }

  @override
  void didUpdateWidget(covariant QueueStatusScreen old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) {
      // Tab ochilganda — darhol yangilab, polling'ni yoqamiz; yopilganda
      // to'xtatamiz (tarmoq/batareya tejamkorligi).
      if (widget.active) {
        if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
        _refresh();
        _startPolling();
      } else {
        _pulse.stop();
        _timer?.cancel();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncBrightness();
      });
    }
  }

  /// Polling'ni (qayta) ishga tushiradi — takrorlanmasligi uchun avval bekor qilinadi.
  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(ApiConfig.queuePollInterval, (_) => _refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Batareya optimizatsiyasi: ilova fonda bo'lsa polling to'xtaydi.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _timer?.cancel();
      _pulse.stop();
    } else if (state == AppLifecycleState.resumed && widget.active) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
      _startPolling();
    }
  }

  Future<void> _refresh() async {
    final app = context.read<AppState>();
    final ticket = app.myTicket;
    if (ticket == null) return;
    final isDemo = ticket.qrToken == null || ticket.qrToken!.startsWith('demo-');
    if (!isDemo) {
      // Real talon — holat FAQAT serverdan keladi. Tarmoq uzilsa oxirgi
      // holat saqlanadi va «oflayn» ko'rsatiladi; soxta navbat harakati
      // QILINMAYDI (aks holda fuqaroga noto'g'ri «chaqirildi» ko'rinardi).
      try {
        final updated = await _api.getTicketStatus(ticket);
        if (!mounted) return;
        setState(() => _offline = false);
        app.setTicket(updated);
      } catch (_) {
        if (mounted) setState(() => _offline = true);
      }
      return;
    }
    // Faqat demo talon tarmoqqa chiqmasdan holatni oldinga suradi.
    if (mounted && !_offline) setState(() => _offline = true);
    _advanceLocally(app, ticket);
  }

  /// Tarmoqsiz demo — holatni oldinga suradi (ovozsiz).
  void _advanceLocally(AppState app, Ticket ticket) {
    if (ticket.position > 0) {
      app.setTicket(ticket.copyWith(position: ticket.position - 1, status: TicketStatus.issued));
    } else {
      switch (ticket.status) {
        case TicketStatus.issued:
          app.setTicket(ticket.copyWith(status: TicketStatus.called));
          break;
        case TicketStatus.called:
          app.setTicket(ticket.copyWith(status: TicketStatus.inService));
          break;
        case TicketStatus.inService:
          app.setTicket(ticket.copyWith(status: TicketStatus.completed));
          break;
        default:
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final ticket = app.myTicket;

    return ListView(
      // Suzuvchi bottom bar ostida oxirgi navbat qatori qolib ketmasin —
      // ilgari ro'yxat bar bilan «yopishib» ko'rinardi.
      padding: EdgeInsets.fromLTRB(16, 16, 16, 104 + MediaQuery.viewPaddingOf(context).bottom),
      children: [
        // Kreativ gradient hero-header — brend ko'k oilasi, shisha doiralar va
        // "jonli" puls halqasi (ekran monitoring xarakterini ta'kidlaydi).
        RepaintBoundary(child: _QueueHeader(t: t, pulse: _pulse)),
        if (_offline && ticket != null) ...[
          const SizedBox(height: 12),
          _amberBanner(t.offlineDemo),
        ],
        const SizedBox(height: 20),
        // Chek endi ilovadan berilmaydi — navbat qabulxona binosidagi kioskdan.
        // Talon (agar biror oqimda o'rnatilgan bo'lsa) baribir ko'rsatiladi.
        if (ticket == null)
          FadeSlideIn(child: _GetTicketNotice(t: t))
        else
          FadeSlideIn(child: _TicketCard(ticket: ticket, pulse: _pulse)),
        const SizedBox(height: 24),
        // «Boshqa navbatlar» yorlig'i olib tashlandi — ro'yxat o'zi tushunarli.
        _OtherQueues(active: widget.active),
      ],
    );
  }

  Widget _amberBanner(String text) {
    const amber = Color(0xFFE0A81E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 16, color: amber),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: amber, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

}

/// «Navbat olish» ogohlantiruvchi kartasi — chek endi ilovadan berilmaydi,
/// fuqaro qabulxona binosidagi kioskdan oladi. Zamonaviy, brend ko'k oilasida,
/// lekin ekranga xalaqit bermaydigan darajada ixcham.
class _GetTicketNotice extends StatelessWidget {
  final Tr t;
  const _GetTicketNotice({required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        // To'liq oq (light) / surface (dark) — shaffof emas; box shadow bilan
        // fon naqshidan aniq ajralib turadi.
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: isDark ? 0.30 : 0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Gradient ikonka — kichik urg'u, salobat beradi.
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppGradients.brand,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: AppColors.navy.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 6)),
                  ],
                ),
                child: const Icon(Icons.confirmation_number_outlined, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.queueGetNoticeTitle,
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: scheme.primary)),
                    const SizedBox(height: 4),
                    Text(t.queueGetNoticeBody,
                        style: TextStyle(fontSize: 13, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.78), fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Yumshoq ajratgich + kiosk izohi.
          Container(height: 1, color: scheme.primary.withValues(alpha: 0.10)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.place_outlined, size: 16, color: scheme.primary.withValues(alpha: 0.8)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t.queueGetNoticeHint,
                    style: TextStyle(fontSize: 12.5, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.6))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final Ticket ticket;
  final Animation<double> pulse;
  const _TicketCard({required this.ticket, required this.pulse});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.ticket(ticket.status, t);
    final calling = ticket.status == TicketStatus.called;
    final active = ticket.status == TicketStatus.issued;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: calling ? meta.color : scheme.outlineVariant, width: calling ? 2 : 1),
        boxShadow: calling ? [BoxShadow(color: meta.color.withValues(alpha: 0.25), blurRadius: 24, spreadRadius: 2)] : null,
      ),
      child: Column(
        children: [
          Text(t.yourNumber, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
          const SizedBox(height: 8),
          // RepaintBoundary — puls faqat raqamni qayta chizadi, butun kartani emas.
          RepaintBoundary(
            child: ScaleTransition(
              // ⚠️ Bu yerda `CurvedAnimation` **yaratilmaydi**: uning konstruktori
              // ota-animatsiyaga status listener qo'shadi va uni faqat `dispose()`
              // olib tashlaydi. Karta esa har 6 soniyalik pollingda qayta
              // quriladi, `_pulse` esa butun sessiya davomida yashaydi — listener'lar
              // cheksiz to'planardi. `drive` + `CurveTween` hech narsaga obuna
              // bo'lmaydi, natija esa aynan bir xil.
              scale: pulse.drive(
                Tween(begin: 1.0, end: calling ? 1.06 : 1.02)
                    .chain(CurveTween(curve: Curves.easeInOut)),
              ),
              child: Text(ticket.number, style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: 2, color: scheme.primary)),
            ),
          ),
          const SizedBox(height: 12),
          // Holat o'zgarganda chip yumshoq fade+scale bilan almashadi.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(anim), child: child),
            ),
            child: Container(
              key: ValueKey(ticket.status),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(30)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(meta.icon, size: 18, color: meta.color),
                  const SizedBox(width: 8),
                  Text(meta.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: meta.color)),
                ],
              ),
            ),
          ),
          if (calling) ...[
            const SizedBox(height: 14),
            Text('${ticket.room}-${t.goToRoom}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: meta.color)),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              _cell(context, Icons.apartment_outlined, t.direction, ticket.directionName),
              const SizedBox(width: 12),
              _cell(context, Icons.meeting_room_outlined, t.room, ticket.room),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _cell(context, Icons.people_outline, t.peopleAhead, ticket.status == TicketStatus.completed ? '—' : '${ticket.position} ${t.people}', animateValue: true),
              const SizedBox(width: 12),
              _cell(context, Icons.schedule, t.estimatedTime, ticket.estimatedWaitMinutes != null ? '~ ${ticket.estimatedWaitMinutes} ${t.waitMinutes}' : '—'),
            ],
          ),
          // Talon QR — chek yo'qolsa ham telefonda ko'rsatiladi. Mas'ul xodim
          // shu QR orqali fuqaroni identifikatsiya qiladi (ADR-019).
          // Talon yakunlangan/bekor qilingan bo'lsa keraksiz — yashiriladi.
          if (ticket.status != TicketStatus.completed &&
              ticket.status != TicketStatus.cancelled &&
              ticket.status != TicketStatus.skipped) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  // QR doim oq fonda — dark rejimda ham skanerlanadi.
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: QrImageView(
                      // ADR-020: QR ichida XOM TOKEN (havola emas) — eshik
                      // kioski skaneri to'g'ridan-to'g'ri tokenni o'qiydi.
                      data: ticket.qrToken ?? ticket.number,
                      size: 132,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      t.qrHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.3, color: scheme.onSurface.withValues(alpha: 0.6)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (active) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline, size: 15, color: scheme.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 6),
                Text(t.pleaseWait, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, IconData icon, String label, String value, {bool animateValue = false}) {
    final scheme = Theme.of(context).colorScheme;
    final valueText = Text(value,
        key: animateValue ? ValueKey(value) : null,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
        maxLines: 1,
        overflow: TextOverflow.ellipsis);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: scheme.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 6),
                Expanded(child: Text(label, style: TextStyle(fontSize: 11.5, color: scheme.onSurface.withValues(alpha: 0.6)), overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 6),
            // Qiymat o'zgarganda yumshoq almashinuv (masalan, "Oldingizda").
            if (animateValue)
              AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: valueText)
            else
              valueText,
          ],
        ),
      ),
    );
  }
}

/// «Qolgan navbatlar» — jonli tablo (`GET /monitor/queue`), 6 soniyada
/// yangilanadi. Tarmoq bo'lmasa oxirgi olingan ro'yxat ko'rsatiladi.
class _OtherQueues extends StatefulWidget {
  final bool active;
  const _OtherQueues({this.active = true});

  @override
  State<_OtherQueues> createState() => _OtherQueuesState();
}

class _OtherQueuesState extends State<_OtherQueues> {
  final _api = QueueApi();
  Timer? _timer;
  List<QueueEntry>? _queues;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    _refresh();
    _timer?.cancel();
    _timer = Timer.periodic(ApiConfig.queuePollInterval, (_) => _refresh());
  }

  @override
  void didUpdateWidget(covariant _OtherQueues old) {
    super.didUpdateWidget(old);
    // Tab yopilsa polling to'xtaydi, ochilsa qayta boshlanadi (tarmoq tejamkorligi).
    if (old.active != widget.active) {
      if (widget.active) {
        _start();
      } else {
        _timer?.cancel();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final list = await _api.getMonitorQueue();
      if (!mounted) return;
      setState(() {
        _queues = list;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      // Avval ma'lumot olingan bo'lsa — uni saqlab qolamiz (miltillamasin).
      setState(() => _failed = _queues == null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_queues == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: _failed
              ? Text(t.loadError,
                  style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.5)))
              : const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2)),
        ),
      );
    }

    final queues = _queues!;
    if (queues.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: Text(t.queueBoardEmpty,
              style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.5))),
        ),
      );
    }

    return Column(
      children: List.generate(queues.length, (i) {
        final q = queues[i];
        final meta = StatusMeta.ticket(q.status, t);
        final dim = q.status == TicketStatus.completed;
        // Kirish: qatorlar ketma-ket (stagger) paydo bo'ladi.
        return FadeSlideIn(
          delay: Duration(milliseconds: i * 55),
          begin: const Offset(0, 14),
          child: Opacity(
            opacity: dim ? 0.6 : 1,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  // To'liq oq karta + yengil soya — fon naqshidan ajralib turadi
                  // (shaffof/glass emas).
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: isDark ? 0.24 : 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Text(q.number, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 12),
                    // Status nuqtasi — yumshoq rangli nur bilan.
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: meta.color,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: meta.color.withValues(alpha: 0.5), blurRadius: 6, spreadRadius: 0.5)],
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(child: Text(meta.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.72)))),
                    Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(width: 4),
                    Text(q.room, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.65))),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// «Navbat holati» ekranining kreativ hero-header'i — brend ko'k gradient,
/// shisha doiralar, oq shisha ikonka + **jonli puls halqasi** (monitoring
/// xarakteriga urg'u) va yuqori o'ngda «Jonli» pill.
class _QueueHeader extends StatelessWidget {
  final Tr t;
  final Animation<double> pulse; // 0↔1 (reverse repeat) — jonli nafas.
  const _QueueHeader({required this.t, required this.pulse});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppGradients.brand,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: AppColors.navy.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Chuqurlik beruvchi shisha doiralar (dashboard banneri kabi).
            const Positioned(top: -28, right: -22, child: GlassCircle(size: 118)),
            const Positioned(bottom: -36, left: -26, child: GlassCircle(size: 98, opacity: 0.06)),
            // «Jonli» belgi — kartaning **tepasiga yopishgan** (tab kabi):
            // tepa burchaklar to'g'ri, faqat pastki burchaklar yumaloq.
            Positioned(top: 0, right: 18, child: _LivePill(pulse: pulse, label: t.liveNow)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  // Oq shisha ikonka + tarqaluvchi jonli halqa (radar-ping).
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: pulse,
                          builder: (context, _) {
                            final v = pulse.value;
                            return Container(
                              width: 40 + 14 * v,
                              height: 40 + 14 * v,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.16 * (1 - v)),
                              ),
                            );
                          },
                        ),
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.monitor_heart_outlined, color: Colors.white, size: 25),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.statusTitle,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, letterSpacing: 0.1)),
                        const SizedBox(height: 4),
                        Text(t.statusSubtitle,
                            style: TextStyle(fontSize: 12.5, height: 1.3, color: Colors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradient ustidagi «Jonli» belgi — oq shisha pill + nafas oluvchi yashil nuqta.
class _LivePill extends StatelessWidget {
  final Animation<double> pulse;
  final String label;
  const _LivePill({required this.pulse, required this.label});

  @override
  Widget build(BuildContext context) {
    const dot = Color(0xFF4ADE9E); // gradient ustida yaqqol ko'rinadigan yashil
    return Container(
      // Tepasi kartaga yopishgan — faqat pastki burchaklar yumaloq (tab).
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
      decoration: const BoxDecoration(
        color: Color(0x33FFFFFF), // white 20%
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, _) {
              final v = 0.45 + 0.55 * pulse.value;
              return Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dot.withValues(alpha: v),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: dot.withValues(alpha: 0.6 * pulse.value), blurRadius: 6, spreadRadius: 0.5)],
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
        ],
      ),
    );
  }
}
