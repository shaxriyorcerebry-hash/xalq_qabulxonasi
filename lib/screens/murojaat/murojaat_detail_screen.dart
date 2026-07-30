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
    final results = await Future.wait([detail, tracked]);
    if (!mounted) return;

    var next = (results[0] as Murojaat?) ?? _m;
    final track = results[1] as TrackResult?;

    // `track` faqat to'ldiradi — to'liq yozuvdagi qiymatni bosib o'tmaydi.
    if (track != null) {
      next = next.copyWith(
        directionId: next.directionId ?? track.directionId,
        receptionTarget: next.receptionTarget ?? track.receptionTarget,
      );
    }
    setState(() => _m = next);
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
                  // Status rangidan yumshoq gradient tus — tekis fondan boyroq.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      meta.color.withValues(alpha: 0.16),
                      meta.color.withValues(alpha: 0.06),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: meta.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(meta.icon, color: meta.color, size: 23),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(meta.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: meta.color))),
                    if (_m.isOverdue)
                      _tag(AppColors.danger, t.overdue, Icons.timer_off_outlined),
                  ],
                ),
              ),
            ),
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
