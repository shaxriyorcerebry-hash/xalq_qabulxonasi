import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/deadline_countdown.dart';
import '../../widgets/status_meta.dart';
import 'murojaat_list_screen.dart' show fmtDate;

class MurojaatDetailScreen extends StatefulWidget {
  final Murojaat murojaat;
  final ValueChanged<Murojaat> onChanged;
  const MurojaatDetailScreen({super.key, required this.murojaat, required this.onChanged});

  @override
  State<MurojaatDetailScreen> createState() => _MurojaatDetailScreenState();
}

class _MurojaatDetailScreenState extends State<MurojaatDetailScreen> {
  final _api = ApplicationsApi();
  late Murojaat _m = widget.murojaat;
  String? _flash;
  bool _busy = false;

  void _apply(Murojaat updated, String flash) {
    setState(() {
      _m = updated;
      _flash = flash;
    });
    widget.onChanged(updated);
  }

  /// API amalini bajaradi; muvaffaqiyatli bo'lsa lokal holatni yangilaydi,
  /// aks holda xato flash ko'rsatadi (server holatni o'zgartirmagan).
  Future<bool> _run(AppState app, Future<bool> Function() action) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      final ok = await action();
      if (!ok && mounted) setState(() => _flash = app.t.loadError);
      return ok;
    } catch (_) {
      if (mounted) setState(() => _flash = app.t.loadError);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  StatusEvent _ev(MurojaatStatus s, {Map<Lang, String>? note}) =>
      StatusEvent(status: s, at: DateTime.now(), note: note);

  // ── Amallar (TZ §5) ───────────────────────────────────────────────
  Future<void> _cancel(AppState app) async {
    // POST /applications/{id}/cancel (TZ §5.1).
    final reason = await _sheet(app, title: app.t.cancelConfirmTitle, hint: app.t.cancelReasonLabel, required: false);
    if (reason == null) return;
    final ok = await _run(app, () => _api.cancel(_m.id, reason: reason.isEmpty ? null : reason));
    if (!ok) return;
    _apply(
      _m.copyWith(status: MurojaatStatus.bekorQilindi, history: [..._m.history, _ev(MurojaatStatus.bekorQilindi)]),
      app.t.cancelDone,
    );
  }

  Future<void> _provideInfo(AppState app) async {
    // POST /applications/{id}/info (PENDING_INFO → IN_PROGRESS).
    final info = await _sheet(app, title: app.t.provideInfo, hint: app.t.provideInfoHint, required: true);
    if (info == null) return;
    final ok = await _run(app, () => _api.provideInfo(_m.id, text: info));
    if (!ok) return;
    _apply(
      _m.copyWith(status: MurojaatStatus.jarayonda, history: [..._m.history, _ev(MurojaatStatus.jarayonda)]),
      app.t.infoSent,
    );
  }

  Future<void> _resolved(AppState app) async {
    // POST /applications/{id}/confirm-close (COMPLETED → CLOSED + baho) (TZ §5.2).
    final rating = await _ratingSheet(app);
    if (rating == null) return;
    final ok = await _run(app, () => _api.confirmClose(_m.id, rating: rating));
    if (!ok) return;
    _apply(
      _m.copyWith(status: MurojaatStatus.yopildi, rating: rating, history: [..._m.history, _ev(MurojaatStatus.yopildi)]),
      app.t.doneThanks,
    );
  }

  Future<void> _notResolved(AppState app) async {
    // POST /applications/{id}/reopen (COMPLETED → REOPENED, izoh majburiy) (TZ §5.2).
    final reason = await _sheet(app, title: app.t.confirmNotDone, hint: app.t.rejectReasonHint, required: true);
    if (reason == null) return;
    final ok = await _run(app, () => _api.reopen(_m.id, comment: reason));
    if (!ok) return;
    final newCount = _m.reopenCount + 1;
    _apply(
      _m.copyWith(
        status: MurojaatStatus.qaytaOchildi,
        reopenCount: newCount,
        history: [..._m.history, _ev(MurojaatStatus.qaytaOchildi)],
      ),
      newCount > 2 ? app.t.reopenLimitReached : app.t.notDoneSent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.murojaat(_m.status, t);

    return Scaffold(
      appBar: AppBar(title: Text(_m.number)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // ── Status banner ──
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Container(
                key: ValueKey(_m.status),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: meta.color.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(meta.icon, color: meta.color),
                    const SizedBox(width: 12),
                    Expanded(child: Text(meta.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: meta.color))),
                    if (_m.isOverdue)
                      _tag(const Color(0xFFD24B4B), t.overdue, Icons.timer_off_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(_m.title[lang]!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 12),
            _meta(context, Icons.category_outlined, '${t.categoryLabel}: ${_m.category[lang]!}'),
            const SizedBox(height: 6),
            _meta(context, Icons.apartment_outlined, _m.directionName),
            const SizedBox(height: 6),
            _meta(context, Icons.flag_outlined, '${t.priorityLabel}: ${StatusMeta.priority(_m.priority, t).label}'),
            const SizedBox(height: 6),
            _meta(context, Icons.event, '${t.submittedLabel}: ${fmtDate(_m.createdAt)}'),
            if (_m.deadline != null) ...[
              const SizedBox(height: 6),
              _meta(context, Icons.timer_outlined, '${t.deadlineLabel}: ${fmtDate(_m.deadline!)}'),
            ],
            if (_m.confirmations > 0) ...[
              const SizedBox(height: 6),
              _meta(context, Icons.how_to_reg, '${t.confirmationsLabel}: ${_m.confirmations}'),
            ],
            // ADR-018 — jonli deadline sanog'i (kommunal SLA soatlarda).
            if (_m.deadline != null && _m.isOpen) ...[
              const SizedBox(height: 14),
              DeadlineCountdown(murojaat: _m),
            ],
            const SizedBox(height: 18),
            Text(_m.body[lang]!, style: TextStyle(fontSize: 14.5, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.85))),

            // ── Mas'ul javobi ──
            if (_m.response != null) ...[
              const SizedBox(height: 22),
              _panel(
                context,
                icon: Icons.assignment_turned_in_outlined,
                label: t.responseLabel,
                body: _m.response![lang]!,
              ),
            ],

            // ── Baho (yopilgan) ──
            if (_m.rating != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('${t.rateTitle}: ', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                  ...List.generate(5, (i) => Icon(
                        i < _m.rating! ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 20,
                        color: const Color(0xFFE0A81E),
                      )),
                ],
              ),
            ],

            // ── Holat tarixi ──
            if (_m.history.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(t.historyLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _Timeline(events: _m.history, t: t),
            ],

            // ── Amallar ──
            ..._actions(context, app, t),

            if (_flash != null) ...[
              const SizedBox(height: 18),
              FadeSlideIn(
                key: ValueKey(_flash),
                begin: const Offset(0, 14),
                duration: const Duration(milliseconds: 350),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: meta.color),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_flash!, style: TextStyle(fontSize: 13, color: meta.color, fontWeight: FontWeight.w600, height: 1.35))),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, AppState app, Tr t) {
    final scheme = Theme.of(context).colorScheme;
    final widgets = <Widget>[];

    if (_m.awaitingConfirm) {
      widgets.addAll([
        const SizedBox(height: 22),
        Text(t.confirmQuestion, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _notResolved(app),
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error, side: BorderSide(color: scheme.error.withValues(alpha: 0.5))),
                icon: const Icon(Icons.close, size: 20),
                label: Text(t.confirmNotDone),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _resolved(app),
                icon: const Icon(Icons.check, size: 20),
                label: Text(t.confirmDone),
              ),
            ),
          ],
        ),
      ]);
    }

    if (_m.needsInfo) {
      widgets.addAll([
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: () => _provideInfo(app),
          icon: const Icon(Icons.upload_file_outlined, size: 20),
          label: Text(t.provideInfo),
        ),
      ]);
    }

    if (_m.canCancel) {
      widgets.addAll([
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _cancel(app),
          style: OutlinedButton.styleFrom(foregroundColor: scheme.error, side: BorderSide(color: scheme.error.withValues(alpha: 0.4))),
          icon: const Icon(Icons.cancel_outlined, size: 20),
          label: Text(t.cancelAppeal),
        ),
      ]);
    }

    return widgets;
  }

  // ── Reusable modal sheet (matn kiritish) ──────────────────────────
  Future<String?> _sheet(AppState app, {required String title, required String hint, required bool required}) {
    final ctrl = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        String? err;
        return StatefulBuilder(builder: (ctx, setSheet) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  autofocus: true,
                  decoration: InputDecoration(hintText: hint, errorText: err),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final v = ctrl.text.trim();
                      if (required && v.isEmpty) {
                        setSheet(() => err = app.t.fillRequired);
                        return;
                      }
                      Navigator.of(ctx).pop(v);
                    },
                    child: Text(app.t.submitBtn),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  // ── Baholash sheet (1-5 yulduz + izoh) ────────────────────────────
  Future<int?> _ratingSheet(AppState app) {
    int stars = 5;
    final comment = TextEditingController();
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheet) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.t.rateTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    return IconButton(
                      onPressed: () => setSheet(() => stars = i + 1),
                      icon: Icon(
                        i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 40,
                        color: const Color(0xFFE0A81E),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: comment,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: app.t.rateCommentHint),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(stars),
                    child: Text(app.t.submitBtn),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _meta(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.onSurface.withValues(alpha: 0.5)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.7)))),
      ],
    );
  }

  Widget _panel(BuildContext context, {required IconData icon, required String label, required String body}) {
    final scheme = Theme.of(context).colorScheme;
    return FadeSlideIn(
      begin: const Offset(0, 18),
      duration: const Duration(milliseconds: 400),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: TextStyle(fontSize: 14, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.85))),
          ],
        ),
      ),
    );
  }

  Widget _tag(Color color, String label, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      );
}

/// Holat tarixi — vertikal timeline (eng eski → yangi).
class _Timeline extends StatelessWidget {
  final List<StatusEvent> events;
  final Tr t;
  const _Timeline({required this.events, required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: List.generate(events.length, (i) {
        final e = events[i];
        final meta = StatusMeta.murojaat(e.status, t);
        final isLast = i == events.length - 1;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(color: meta.color, shape: BoxShape.circle),
                  ),
                  if (!isLast)
                    Expanded(child: Container(width: 2, color: scheme.outlineVariant)),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meta.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: meta.color)),
                      const SizedBox(height: 2),
                      Text(fmtDate(e.at), style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.55))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
