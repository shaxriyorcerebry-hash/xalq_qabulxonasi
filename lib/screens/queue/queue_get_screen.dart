import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class QueueGetScreen extends StatefulWidget {
  const QueueGetScreen({super.key});

  @override
  State<QueueGetScreen> createState() => _QueueGetScreenState();
}

class _QueueGetScreenState extends State<QueueGetScreen> {
  int? _selected;

  Ticket _buildTicket(Direction dir) {
    // Dizayn mock — raqam yo'nalish kodi + navbat soniga qarab.
    final n = (dir.waitingCount + 45).toString().padLeft(3, '0');
    final est = _estimate(dir.waitingCount);
    return Ticket(
      number: '${dir.code}-$n',
      directionName: dir.name,
      responsible: dir.responsible,
      room: dir.room,
      peopleAhead: dir.waitingCount,
      estimatedTime: est,
    );
  }

  String _estimate(int ahead) {
    final now = DateTime.now();
    final t = now.add(Duration(minutes: 4 * ahead + 5));
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  void _confirm(Direction dir) {
    final app = context.read<AppState>();
    final ticket = _buildTicket(dir);
    app.setTicket(ticket);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TicketSheet(ticket: ticket),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        ScreenHeader(title: t.getTitle, subtitle: t.getSubtitle, icon: Icons.confirmation_number_outlined),
        const SizedBox(height: 20),
        SectionLabel(t.selectDirection, icon: Icons.list_alt_outlined),
        ...AppData.directions.asMap().entries.map((e) {
          final i = e.key;
          final dir = e.value;
          final selected = _selected == i;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _selected = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? scheme.primary : scheme.outlineVariant,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: selected ? 0.16 : 0.08),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(dir.icon, color: scheme.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dir.name[lang]!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                                const SizedBox(width: 4),
                                Text('${t.room} ${dir.room}', style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                                const SizedBox(width: 12),
                                Icon(Icons.people_outline, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                                const SizedBox(width: 4),
                                Text('${dir.waitingCount} ${t.people}', style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _selected == null ? null : () => _confirm(AppData.directions[_selected!]),
          icon: const Icon(Icons.confirmation_number_outlined, size: 20),
          label: Text(t.getTicketBtn),
        ),
      ],
    );
  }
}

/// Olingan talon bottom-sheet ko'rinishi (chek uslubida).
class _TicketSheet extends StatelessWidget {
  final Ticket ticket;
  const _TicketSheet({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 20),
          Icon(Icons.check_circle, color: scheme.primary, size: 52),
          const SizedBox(height: 12),
          Text(t.yourTicket, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          // ── Talon kartasi ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(t.ticketNumber, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  ticket.number,
                  style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: 2),
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: Colors.white.withValues(alpha: 0.25)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _stat(t.direction, ticket.directionName[lang]!),
                    _stat(t.room, ticket.room),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _stat(t.peopleAhead, '${ticket.peopleAhead} ${t.people}'),
                    _stat(t.estimatedTime, '~ ${ticket.estimatedTime}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.ticketSaved,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.ok),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
