import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class QueueStatusScreen extends StatefulWidget {
  const QueueStatusScreen({super.key});

  @override
  State<QueueStatusScreen> createState() => _QueueStatusScreenState();
}

class _QueueStatusScreenState extends State<QueueStatusScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
    // Jonli demo — har 4 soniyada holatni oldinga suradi.
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _advance());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _advance() {
    final app = context.read<AppState>();
    final ticket = app.myTicket;
    if (ticket == null) return;
    if (ticket.peopleAhead > 0) {
      app.setTicket(ticket.copyWith(peopleAhead: ticket.peopleAhead - 1, status: TicketStatus.waiting));
    } else {
      switch (ticket.status) {
        case TicketStatus.waiting:
          app.setTicket(ticket.copyWith(status: TicketStatus.calling));
          break;
        case TicketStatus.calling:
          app.setTicket(ticket.copyWith(status: TicketStatus.serving));
          break;
        case TicketStatus.serving:
          app.setTicket(ticket.copyWith(status: TicketStatus.done));
          break;
        case TicketStatus.done:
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
            _LiveBadge(label: t.liveNow),
          ],
        ),
        const SizedBox(height: 20),
        if (ticket == null) _emptyState(context, app) else _TicketCard(ticket: ticket, pulse: _pulse),
        const SizedBox(height: 24),
        SectionLabel(t.remainingQueues, icon: Icons.list_alt_outlined),
        _OtherQueues(),
      ],
    );
  }

  Widget _emptyState(BuildContext context, AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.confirmation_number_outlined, size: 54, color: scheme.onSurface.withValues(alpha: 0.25)),
          const SizedBox(height: 16),
          Text(t.noActiveTicket, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            t.noActiveTicketHint,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35),
          ),
        ],
      ),
    );
  }
}

/// Statusга oid rang/matn/ikonka.
class _StatusMeta {
  final Color color;
  final String label;
  final IconData icon;
  const _StatusMeta(this.color, this.label, this.icon);

  static _StatusMeta of(TicketStatus s, Tr t) {
    switch (s) {
      case TicketStatus.waiting:
        return _StatusMeta(const Color(0xFF1E5FBF), t.statusWaiting, Icons.hourglass_bottom);
      case TicketStatus.calling:
        return _StatusMeta(const Color(0xFF1E9E6A), t.statusCalling, Icons.campaign);
      case TicketStatus.serving:
        return _StatusMeta(const Color(0xFFE0A81E), t.statusServing, Icons.meeting_room);
      case TicketStatus.done:
        return _StatusMeta(const Color(0xFF7A8798), t.statusDone, Icons.check_circle);
    }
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
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final meta = _StatusMeta.of(ticket.status, t);
    final calling = ticket.status == TicketStatus.calling;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: calling ? meta.color : scheme.outlineVariant, width: calling ? 2 : 1),
        boxShadow: calling
            ? [BoxShadow(color: meta.color.withValues(alpha: 0.25), blurRadius: 24, spreadRadius: 2)]
            : null,
      ),
      child: Column(
        children: [
          Text(t.yourNumber, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
          const SizedBox(height: 8),
          ScaleTransition(
            scale: Tween(begin: 1.0, end: calling ? 1.06 : 1.02).animate(CurvedAnimation(parent: pulse, curve: Curves.easeInOut)),
            child: Text(
              ticket.number,
              style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: 2, color: scheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          // ── Status chip ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: meta.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(meta.icon, size: 18, color: meta.color),
                const SizedBox(width: 8),
                Text(meta.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: meta.color)),
              ],
            ),
          ),
          if (calling) ...[
            const SizedBox(height: 14),
            Text(
              '${ticket.room}-${t.goToRoom}',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: meta.color),
            ),
          ],
          const SizedBox(height: 20),
          // ── Info grid ──
          Row(
            children: [
              _cell(context, Icons.person_outline, t.responsible, ticket.responsible[lang]!),
              const SizedBox(width: 12),
              _cell(context, Icons.meeting_room_outlined, t.room, ticket.room),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _cell(context, Icons.people_outline, t.peopleAhead, ticket.status == TicketStatus.done ? '—' : '${ticket.peopleAhead} ${t.people}'),
              const SizedBox(width: 12),
              _cell(context, Icons.schedule, t.estimatedTime, '~ ${ticket.estimatedTime}'),
            ],
          ),
          if (ticket.status == TicketStatus.waiting) ...[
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

  Widget _cell(BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: scheme.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label, style: TextStyle(fontSize: 11.5, color: scheme.onSurface.withValues(alpha: 0.6)), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _OtherQueues extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: AppData.otherQueues.map((q) {
        final meta = _StatusMeta.of(q.status, t);
        final dim = q.status == TicketStatus.done;
        return Opacity(
          opacity: dim ? 0.5 : 1,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Text(q.number, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(width: 12),
                Container(width: 8, height: 8, decoration: BoxDecoration(color: meta.color, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(meta.label, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.65))),
                ),
                Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.45)),
                const SizedBox(width: 4),
                Text(q.room, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
              ],
            ),
          ),
        );
      }).toList(),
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
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: _c,
            child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: color, shape: BoxShape.circle)),
          ),
          const SizedBox(width: 6),
          Text(widget.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
