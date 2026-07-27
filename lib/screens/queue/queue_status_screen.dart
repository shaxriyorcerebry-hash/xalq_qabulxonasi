import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/config.dart';
import '../../core/qr_brightness.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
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
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
    _startPolling();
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
    } else if (state == AppLifecycleState.resumed) {
      _startPolling();
    }
  }

  Future<void> _refresh() async {
    final app = context.read<AppState>();
    final ticket = app.myTicket;
    if (ticket == null) return;
    final isDemo = ticket.qrToken == null || ticket.qrToken!.startsWith('demo-');
    if (!isDemo) {
      try {
        final updated = await _api.getTicketStatus(ticket);
        if (!mounted) return;
        setState(() => _offline = false);
        app.setTicket(updated);
        return;
      } catch (_) {
        if (mounted) setState(() => _offline = true);
      }
    } else {
      if (mounted && !_offline) setState(() => _offline = true);
    }
    _advanceLocally(app, ticket); // demo / tarmoq yo'q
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: ScreenHeader(title: t.statusTitle, subtitle: t.statusSubtitle, icon: Icons.monitor_heart_outlined)),
            // RepaintBoundary — pulslanuvchi badge butun ekranni qayta chizdirmasin.
            RepaintBoundary(child: _LiveBadge(label: t.liveNow)),
          ],
        ),
        if (_offline && ticket != null) ...[
          const SizedBox(height: 12),
          _amberBanner(t.offlineDemo),
        ],
        const SizedBox(height: 20),
        if (ticket == null) _emptyState(context, app) else FadeSlideIn(child: _TicketCard(ticket: ticket, pulse: _pulse)),
        const SizedBox(height: 24),
        SectionLabel(t.remainingQueues, icon: Icons.list_alt_outlined),
        const _OtherQueues(),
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

  Widget _emptyState(BuildContext context, AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Icon(Icons.confirmation_number_outlined, size: 54, color: scheme.onSurface.withValues(alpha: 0.25)),
          const SizedBox(height: 16),
          Text(t.noActiveTicket, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(t.noActiveTicketHint, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35)),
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
              scale: Tween(begin: 1.0, end: calling ? 1.06 : 1.02).animate(CurvedAnimation(parent: pulse, curve: Curves.easeInOut)),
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
  const _OtherQueues();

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
    _refresh();
    _timer = Timer.periodic(ApiConfig.queuePollInterval, (_) => _refresh());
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
            opacity: dim ? 0.5 : 1,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Text(q.number, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 12),
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: meta.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(meta.label, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.65)))),
                  Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.45)),
                  const SizedBox(width: 4),
                  Text(q.room, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _LiveBadge extends StatefulWidget {
  final String label;
  const _LiveBadge({required this.label});
  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF1E9E6A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(opacity: _c, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: color, shape: BoxShape.circle))),
          const SizedBox(width: 6),
          Text(widget.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
