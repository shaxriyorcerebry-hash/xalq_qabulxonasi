import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/qr_brightness.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';

class QueueGetScreen extends StatefulWidget {
  const QueueGetScreen({super.key});

  @override
  State<QueueGetScreen> createState() => _QueueGetScreenState();
}

class _QueueGetScreenState extends State<QueueGetScreen> {
  final _api = QueueApi();
  List<Direction> _directions = const [];
  int? _selected;
  bool _loading = true;
  bool _offline = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _offline = false;
    });
    try {
      final dirs = await _api.getDirections();
      if (!mounted) return;
      setState(() {
        _directions = dirs.isEmpty ? AppData.directions : dirs;
        _offline = dirs.isEmpty;
        _loading = false;
      });
    } catch (_) {
      // Tarmoq yo'q → demo fallback (ilova dizayn ko'rigi uchun ishlayveradi).
      if (!mounted) return;
      setState(() {
        _directions = AppData.directions;
        _offline = true;
        _loading = false;
      });
    }
  }

  Future<void> _getTicket(AppState app) async {
    if (_selected == null) return;
    final dir = _directions[_selected!];
    setState(() => _submitting = true);
    Ticket ticket;
    try {
      ticket = await _api.createTicket(direction: dir, apiLang: app.apiLang, directionName: dir.name(app.lang));
    } catch (_) {
      ticket = AppData.demoTicket(dir, app.lang); // fallback
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    app.setTicket(ticket);
    // ADR-020 — chek QR ko'rsatilar ekan yorqinlik maksimal, yopilganda qaytadi.
    QrBrightness.boost();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TicketSheet(ticket: ticket),
    ).whenComplete(QrBrightness.restore);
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
        FadeSlideIn(child: ScreenHeader(title: t.getTitle, subtitle: t.getSubtitle, icon: Icons.confirmation_number_outlined)),
        if (_offline) ...[
          const SizedBox(height: 12),
          _OfflineBanner(text: t.offlineDemo),
        ],
        const SizedBox(height: 20),
        SectionLabel(t.selectDirection, icon: Icons.list_alt_outlined),
        if (_loading)
          ...List.generate(4, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: _SkeletonTile()))
        else
          ...List.generate(_directions.length, (i) {
            final dir = _directions[i];
            final selected = _selected == i;
            // Kirish: ketma-ket (stagger) + bosim effekti.
            return FadeSlideIn(
              delay: Duration(milliseconds: i * 60),
              begin: const Offset(0, 18),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Pressable(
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
                          border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 1.8 : 1),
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
                              child: Icon(AppData.directionIcon(i), color: scheme.primary, size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(dir.name(lang), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                                      const SizedBox(width: 4),
                                      Text('${t.room} ${dir.room}', style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                                      if (dir.department != null && dir.department!.isNotEmpty) ...[
                                        const SizedBox(width: 12),
                                        Icon(Icons.apartment_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                                        const SizedBox(width: 4),
                                        Flexible(child: Text(dir.department!, style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6)), overflow: TextOverflow.ellipsis)),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.3)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: (_selected == null || _submitting) ? null : () => _getTicket(app),
          icon: _submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.confirmation_number_outlined, size: 20),
          label: Text(t.getTicketBtn),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final String text;
  const _OfflineBanner({required this.text});
  @override
  Widget build(BuildContext context) {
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

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 76,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Container(width: 46, height: 46, decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(13))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 160, height: 12, color: scheme.surfaceContainerLow),
                const SizedBox(height: 8),
                Container(width: 100, height: 10, color: scheme.surfaceContainerLow),
              ],
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
    );
  }
}

/// Olingan talon (chek uslubi + QR).
class _TicketSheet extends StatelessWidget {
  final Ticket ticket;
  const _TicketSheet({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final wait = ticket.estimatedWaitMinutes;

    return Container(
      decoration: BoxDecoration(color: scheme.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 18),
            Icon(Icons.check_circle, color: scheme.primary, size: 48),
            const SizedBox(height: 10),
            Text(t.yourTicket, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [scheme.primary, scheme.secondary], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(t.ticketNumber, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  const SizedBox(height: 6),
                  // Raqam — yumshoq "pop" bilan paydo bo'ladi.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.85, end: 1),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                    child: Text(ticket.number, style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  ),
                  const SizedBox(height: 14),
                  // QR — raqamdan biroz keyin kirib keladi.
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 150),
                    begin: const Offset(0, 14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: QrImageView(
                        // ADR-020: QR ichida XOM TOKEN (havola emas).
                        data: ticket.qrToken ?? ticket.number,
                        size: 128,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(t.qrHint, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                  const SizedBox(height: 14),
                  Container(height: 1, color: Colors.white.withValues(alpha: 0.25)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _stat(t.direction, ticket.directionName),
                      _stat(t.room, ticket.room),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _stat(t.peopleAhead, '${ticket.position} ${t.people}'),
                      _stat(t.estimatedTime, wait != null ? '~ $wait ${t.waitMinutes}' : '—'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(t.ticketSaved, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(t.ok)),
          ],
        ),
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
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
