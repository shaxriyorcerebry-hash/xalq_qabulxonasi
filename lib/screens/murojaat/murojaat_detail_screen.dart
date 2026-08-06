import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../core/directory_store.dart';
import '../../core/l10n.dart';
import '../../core/submission_store.dart';
import '../../core/theme.dart';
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

  /// Shu qurilmadan yuborilgan bo'lsa — tanlangan yo'l (yo'nalish/masala).
  /// Server bu maydonlarni qaytarmaydi, shuning uchun zaxira manba.
  SubmittedChoice? _localChoice;

  @override
  void initState() {
    super.initState();
    _localChoice = SubmissionStore.read(_m.number);
    // Ro'yxat (`/applications/mine`) qisqartirilgan yozuv qaytaradi — unda
    // javob matni va biriktirilgan fayllar bo'lmasligi mumkin. To'liq
    // yozuvni `/applications/{id}` dan olamiz: ekran darhol mavjud ma'lumot
    // bilan ochiladi, qolgani kelgach o'zi to'ldiriladi.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDetail());
  }

  /// Yo'nalish nomi — **uch pog'onali** manba:
  ///  1. Server nomni obyekt sifatida bergan (yangi kontrakt) — eng ishonchli
  ///  2. Faqat `direction_id` kelgan → `/kiosk/directions` ma'lumotnomasidan
  ///     tarjima qilinadi (tokensiz, barcha qurilmada ishlaydi)
  ///  3. Ikkalasi ham bo'lmasa — shu qurilmada yuborilgan tanlov
  String _directionName(Lang lang) {
    final dir = DirectoryStore.instance;
    final fromServer = _m.direction[lang] ?? '';
    if (fromServer.isNotEmpty) return fromServer;

    // Server yoki lokal nusxadagi **id** → ma'lumotnomadan joriy tilda nom.
    final byId = dir.directionName(_m.directionId ?? _localChoice?.directionId, lang);
    if (byId.isNotEmpty) return byId;

    // Ma'lumotnoma hali yuklanmagan bo'lsa — yuborilgan paytdagi nom.
    return _localChoice?.directionName ?? '';
  }

  /// Masala nomi — yo'nalish bilan bir xil zanjir.
  String _issueName(Lang lang) {
    final dir = DirectoryStore.instance;
    final fromServer = _m.issue[lang] ?? '';
    if (fromServer.isNotEmpty) return fromServer;

    final byId = dir.issueName(_m.issueId ?? _localChoice?.issueId, lang);
    if (byId.isNotEmpty) return byId;

    return _localChoice?.issueName ?? '';
  }

  /// Kimga yuborilgan: avval server, bo'lmasa qurilmadagi nusxa.
  String? get _receptionTarget => _m.receptionTarget ?? _localChoice?.receptionTarget;

  /// Tafsilotni **ikkita manbadan** to'ldiradi (parallel so'rov):
  ///
  ///  • `GET /applications/{id}` — to'liq yozuv (matn, javob, fayllar, tarix)
  ///  • `GET /applications/track/{number}` — **ommaviy** endpoint; u
  ///    `direction_id` va `reception_target` ni ishonchli qaytaradi
  ///
  /// Nega ikkalasi: `mine`/`{id}` javobida yo'nalish maydoni bo'lmasligi
  /// mumkin (backend yangi kontrakti hali deploy qilinmagan bo'lsa), `track`
  /// esa `direction_id` ni allaqachon beradi. Yetishmagan maydon shundan
  /// to'ldiriladi — natijada yo'nalish **barcha qurilmada** va eski
  /// murojaatlarda ham ko'rinadi.
  Future<void> _loadDetail() async {
    final detail = _safe(() => _api.fetchDetail(_m.id));
    final tracked = _safe(() => _api.track(_m.number));
    // Fuqaro-tomon timeline (2026-08-04) — alohida endpoint.
    final history = _api.fetchHistory(_m.id);
    final results = await Future.wait([detail, tracked, history]);
    if (!mounted) return;

    var next = (results[0] as Murojaat?) ?? _m;
    final track = results[1] as TrackResult?;
    final events = results[2] as List<StatusEvent>;

    // `track` faqat to'ldiradi — to'liq yozuvdagi qiymatni bosib o'tmaydi.
    if (track != null) {
      next = next.copyWith(
        directionId: next.directionId ?? track.directionId,
        receptionTarget: next.receptionTarget ?? track.receptionTarget,
      );
    }
    // Serverdan kelgan timeline — bo'sh bo'lmasa embedded tarixning o'rnini oladi.
    if (events.isNotEmpty) {
      next = next.copyWith(history: events);
    }
    setState(() => _m = next);
  }

  /// Timeline'dan `FORWARDED` bandidagi tashkilot nomi (bo'lsa) — stepper
  /// «Tashkilotga yo'naltirildi» bosqichi ostida ko'rsatiladi.
  String? get _forwardedOrg {
    for (final e in _m.history) {
      if (e.status == MurojaatStatus.yonaltirildi && e.note != null) {
        final name = e.note![Lang.uz] ?? '';
        if (name.isNotEmpty) return name;
      }
    }
    return null;
  }

  /// Xatoni yutib `null` qaytaradi — bitta manba yiqilsa ikkinchisi ishlaydi.
  Future<T?> _safe<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }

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

  Future<void> _resolved(AppState app) async {
    // POST /applications/{id}/confirm-close (COMPLETED → CLOSED + baho) (TZ §5.2).
    final result = await _ratingSheet(app);
    if (result == null) return;
    final ok = await _run(app, () => _api.confirmClose(_m.id, rating: result.rating, comment: result.comment));
    if (!ok) return;
    _apply(
      _m.copyWith(status: MurojaatStatus.yopildi, rating: result.rating, history: [..._m.history, _ev(MurojaatStatus.yopildi)]),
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
    // Soddalashtirilgan 3-holat (Jarayon · Biriktirilgan · Yakunlagan) —
    // banner tepasidagi tab shu bilan ko'rsatiladi.
    final ps = PathStatus.of(_m.status, t);
    final org = _forwardedOrg;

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
                decoration: BoxDecoration(
                  // Status rangidan yumshoq gradient tus — tekis fondan boyroq.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ps.color.withValues(alpha: 0.16),
                      ps.color.withValues(alpha: 0.06),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ps.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(ps.icon, color: ps.color, size: 23),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Biriktirilgan tashkilot nomi (bo'lsa) — asosiy matn.
                            if (org != null && org.isNotEmpty) ...[
                              Text(t.responsibleOrg,
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.55))),
                              const SizedBox(height: 2),
                              Text(org,
                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                            ] else
                              Text(ps.label,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ps.color)),
                            // Holat tushuntirishi — fuqaroga jarayon tushunarli.
                            if (_bannerDesc(t) != null) ...[
                              const SizedBox(height: 5),
                              Text(_bannerDesc(t)!,
                                  style: TextStyle(fontSize: 12.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.7))),
                            ],
                            if (_m.isOverdue) ...[
                              const SizedBox(height: 8),
                              _tag(AppColors.danger, t.overdue, Icons.timer_off_outlined),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ── Ariza yo'li (stepper) ──
            // Bekor/rad holatida ko'rsatilmaydi — banner yetarli.
            if (_StatusPath.visibleFor(_m.status)) ...[
              const SizedBox(height: 16),
              FadeSlideIn(
                begin: const Offset(0, 16),
                duration: const Duration(milliseconds: 400),
                child: _StatusPath(status: _m.status, t: t, forwardedOrg: _forwardedOrg),
              ),
            ],
            // ── Kioskda olingan navbat taloni (bo'lsa) ──
            if (_m.queueTicket != null) ...[
              const SizedBox(height: 12),
              _TicketBlock(ticket: _m.queueTicket!, t: t),
            ],
            const SizedBox(height: 20),
            Text(_m.title[lang]!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 12),
            // Murojaat yo'li: kimga → yo'nalish → masala. Server bu
            // maydonlarni bo'sh qaytarishi mumkin (biriktirilmagan bo'lsa) —
            // bunda qator umuman chizilmaydi, yarim qator qolmaydi.
            if (t.receptionTargetName(_receptionTarget).isNotEmpty) ...[
              _meta(context, Icons.account_balance_outlined,
                  '${t.arizaTargetLabel}: ${t.receptionTargetName(_receptionTarget)}'),
              const SizedBox(height: 6),
            ],
            if (_directionName(lang).isNotEmpty) ...[
              _meta(context, Icons.list_alt_outlined, '${t.directionLabel}: ${_directionName(lang)}'),
              const SizedBox(height: 6),
            ],
            if (_issueName(lang).isNotEmpty) ...[
              _meta(context, Icons.help_outline, '${t.issueLabel}: ${_issueName(lang)}'),
              const SizedBox(height: 6),
            ],
            // Kategoriya va ustuvorlik ko'rsatilmaydi: fuqaro ilovada ularni
            // tanlamaydi (murojaat yo'li «kimga → yo'nalish → masala»),
            // shuning uchun bu qatorlar unga hech narsa aytmaydi.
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

            // ── Biriktirilgan fayllar (faqat ko'rish) ──
            if (_m.attachments.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(t.attachedFilesLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              _Attachments(items: _m.attachments),
            ],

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
                        color: AppColors.warning,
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

  /// Banner ostidagi holat tushuntirishi — 3 bosqichga mos; terminal
  /// holatlarda (rad/bekor) ko'rsatilmaydi (banner rangi/nomi yetarli).
  String? _bannerDesc(Tr t) {
    if (_m.status == MurojaatStatus.radEtildi || _m.status == MurojaatStatus.bekorQilindi) {
      return null;
    }
    return switch (_StatusPath.stepOf(_m.status)) {
      0 => t.bannerInProgress,
      1 => t.bannerAssigned,
      _ => t.bannerDone,
    };
  }

  /// `resolution_reason` → kontekst matni (`completed`/`deadline`), yoki `null`.
  String? _resolutionText(Tr t) => switch (_m.resolutionReason) {
        'completed' => t.resolCompleted,
        'deadline' => t.resolDeadline,
        _ => null,
      };

  List<Widget> _actions(BuildContext context, AppState app, Tr t) {
    final scheme = Theme.of(context).colorScheme;
    final widgets = <Widget>[];

    if (_m.awaitingConfirm) {
      widgets.addAll([
        const SizedBox(height: 22),
        FadeSlideIn(
          begin: const Offset(0, 16),
          duration: const Duration(milliseconds: 400),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                Icon(Icons.help_outline, size: 26, color: scheme.primary),
                const SizedBox(height: 10),
                // `resolution_reason` bo'lsa — kontekst («Tashkilot javob berdi»
                // yoki «Muddat tugadi»); aks holda ko'rsatilmaydi.
                if (_resolutionText(t) != null) ...[
                  Text(_resolutionText(t)!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: scheme.primary)),
                  const SizedBox(height: 6),
                ],
                Text(t.confirmQuestion,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(t.confirmHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.6))),
                const SizedBox(height: 16),
                Row(
                  children: [
                    // «Yo'q» — qizil (hal etilmadi → reopen, izoh so'raladi).
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _notResolved(app),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close, size: 20),
                        label: Text(t.confirmNotDone),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // «Ha» — yashil (hal etildi → 1-5 baho so'raladi, keyin yopiladi).
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _resolved(app),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.check, size: 20),
                        label: Text(t.confirmDone),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
      // Sheet yopilgach controller tozalanadi (leak bo'lmasin).
    ).whenComplete(ctrl.dispose);
  }

  // ── Baholash sheet (1-5 yulduz + izoh) ────────────────────────────
  Future<({int rating, String? comment})?> _ratingSheet(AppState app) {
    int stars = 5;
    final comment = TextEditingController();
    return showModalBottomSheet<({int rating, String? comment})>(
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
                        color: AppColors.warning,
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
                    onPressed: () {
                      final c = comment.text.trim();
                      Navigator.of(ctx).pop((rating: stars, comment: c.isEmpty ? null : c));
                    },
                    child: Text(app.t.submitBtn),
                  ),
                ),
              ],
            ),
          );
        });
      },
      // Sheet yopilgach controller tozalanadi (leak bo'lmasin).
    ).whenComplete(comment.dispose);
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

/// Biriktirilgan fayllar — **faqat ko'rish**. Yuborilgandan keyin fayllarni
/// o'zgartirib yoki o'chirib bo'lmaydi, shuning uchun bu yerda hech qanday
/// amal tugmasi yo'q: rasmlar eskiz sifatida, boshqa turlar nom bilan.
class _Attachments extends StatelessWidget {
  final List<MurojaatAttachment> items;
  const _Attachments({required this.items});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: items.map((a) {
        if (a.isImage && a.url.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              a.url,
              width: 84,
              height: 84,
              fit: BoxFit.cover,
              // Rasm yuklanmasa (havola eskirgan/ruxsat yo'q) — neytral blok.
              errorBuilder: (_, _, _) => _fileChip(scheme, a.name),
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : Container(
                      width: 84,
                      height: 84,
                      color: scheme.surfaceContainerLow,
                      alignment: Alignment.center,
                      child: const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
            ),
          );
        }
        return _fileChip(scheme, a.name);
      }).toList(),
    );
  }

  Widget _fileChip(ColorScheme scheme, String name) => Container(
        width: 84,
        height: 84,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.insert_drive_file_outlined, size: 26, color: scheme.primary),
            if (name.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9.5, color: scheme.onSurface.withValues(alpha: 0.7)),
              ),
            ],
          ],
        ),
      );
}

/// Holat tarixi — vertikal timeline (eng eski → yangi).
/// Ariza yo'li — soddalashtirilgan **3 bosqichli** vertikal stepper
/// (yetkazib berish kuzatuvi uslubi). 12 status shu 3 bosqichga moslanadi:
///  0. Jarayonda · 1. Tashkilotga yo'naltirildi · 2. Ariza ko'rib chiqildi
///
/// ⚠️ Hokimga eskalatsiya bu yerda **ko'rsatilmaydi** (ichki jarayon).
/// Bekor qilingan / rad etilgan murojaatlarda yo'l chizilmaydi — status banner
/// buni allaqachon aniq bildiradi.
class _StatusPath extends StatelessWidget {
  final MurojaatStatus status;
  final Tr t;

  /// «Tashkilotga yo'naltirildi» bosqichi ostida ko'rinadigan tashkilot nomi
  /// (timeline'dagi `FORWARDED` bandidan) — bo'lmasa ko'rsatilmaydi.
  final String? forwardedOrg;
  const _StatusPath({required this.status, required this.t, this.forwardedOrg});

  /// Joriy statusni 3 bosqichdan biriga moslaydi.
  static int stepOf(MurojaatStatus s) {
    switch (s) {
      case MurojaatStatus.yonaltirildi:
        return 1;
      case MurojaatStatus.bajarildi:
      case MurojaatStatus.yopildi:
        return 2;
      default:
        // yangi · biriktirilmagan · biriktirildi · korilmoqda · jarayonda ·
        // malumotKutilmoqda · qaytaOchildi — hammasi «Jarayonda».
        return 0;
    }
  }

  /// Bekor/rad holatida yo'l ko'rsatilmaydi.
  static bool visibleFor(MurojaatStatus s) =>
      s != MurojaatStatus.bekorQilindi && s != MurojaatStatus.radEtildi;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = stepOf(status);
    // Bosqich urg'u ranglari: Jarayon (amber) · Biriktirilgan (yashil) ·
    // Yakunlagan (yashil). «biriktirilmagan» kabi oraliq statuslar «Jarayon»ga
    // yig'iladi — fuqaroga faqat 3 ta soddalashtirilgan holat ko'rinadi.
    const accents = [AppColors.warning, AppColors.success, AppColors.success];
    final icons = [Icons.autorenew, Icons.link_rounded, Icons.verified_outlined];
    final labels = [t.pathStep1, t.pathStep2, t.pathStep3];
    // Biriktirilgan bosqich — tashkilot nomi yetib kelgan bo'lsa yashil check.
    final assignedStep = forwardedOrg != null && forwardedOrg!.isNotEmpty ? 1 : -1;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(t.pathTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < 3; i++)
            _StepRow(
              label: labels[i],
              // 2-bosqich ostida tashkilot nomi (bo'lsa).
              subtitle: i == 1 ? forwardedOrg : null,
              icon: icons[i],
              accent: accents[i],
              done: i < active,
              current: i == active,
              assigned: i == assignedStep && i <= active,
              isLast: i == 2,
            ),
        ],
      ),
    );
  }
}

/// Stepperning bitta bosqichi — chap tomonda nuqta + ulovchi chiziq.
class _StepRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final bool done;
  final bool current;
  final bool isLast;

  /// Ariza shu bosqichda tashkilotga **biriktirilgan** — yashil check
  /// (joriy yoki o'tgan bo'lsa ham yashil qoladi).
  final bool assigned;

  const _StepRow({
    required this.label,
    this.subtitle,
    required this.icon,
    required this.accent,
    required this.done,
    required this.current,
    required this.isLast,
    this.assigned = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reached = done || current;
    // Biriktirilgan bosqich — doim yashil check. Aks holda: bajarilgan → brend
    // ko'ki (check); joriy → o'z urg'u rangi; kelgusi → neytral kontur.
    final dotColor = assigned
        ? AppColors.success
        : done
            ? scheme.primary
            : current
                ? accent
                : scheme.surfaceContainerLow;
    final iconColor = (reached || assigned) ? Colors.white : scheme.onSurface.withValues(alpha: 0.4);
    final labelColor = assigned
        ? AppColors.success
        : current
            ? accent
            : done
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.45);
    // Biriktirilgan yoki bajarilgan bosqichda check ikonkasi.
    final showCheck = assigned || done;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: (reached || assigned) ? null : Border.all(color: scheme.outlineVariant, width: 1.5),
                  // Joriy bosqich — yumshoq rangli nur (diqqatni tortadi).
                  boxShadow: current
                      ? [BoxShadow(color: dotColor.withValues(alpha: 0.35), blurRadius: 10, spreadRadius: 1)]
                      : null,
                ),
                child: Icon(showCheck ? Icons.check : icon, size: 16, color: iconColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.5,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: done
                        ? (assigned ? AppColors.success : scheme.primary)
                        : scheme.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 5, bottom: isLast ? 6 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kioskda olingan navbat taloni bloki — ilova faqat **kuzatadi**
/// (`queue_ticket`, 2026-08-04). Chek fuqaro kioskда oladi.
class _TicketBlock extends StatelessWidget {
  final MurojaatTicket ticket;
  final Tr t;
  const _TicketBlock({required this.ticket, required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.ticket(ticket.status, t);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: meta.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.confirmation_number_outlined, color: meta.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t.ticketLabel}: ${ticket.number}',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(meta.icon, size: 14, color: meta.color),
                    const SizedBox(width: 5),
                    Text(meta.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: meta.color)),
                    if (ticket.room.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.meeting_room_outlined, size: 14, color: scheme.onSurface.withValues(alpha: 0.5)),
                      const SizedBox(width: 4),
                      Text('${ticket.room}-${t.room}',
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
                    decoration: BoxDecoration(
                      color: meta.color,
                      shape: BoxShape.circle,
                      // Nuqta atrofida yumshoq rangli nur — timeline jonliroq.
                      boxShadow: [
                        BoxShadow(color: meta.color.withValues(alpha: 0.45), blurRadius: 8, spreadRadius: 1),
                      ],
                    ),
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
