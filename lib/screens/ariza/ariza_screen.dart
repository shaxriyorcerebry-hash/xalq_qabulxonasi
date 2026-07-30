import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/applications_api.dart';
import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/submission_store.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/fx.dart';
import '../../widgets/common.dart';

class ArizaScreen extends StatefulWidget {
  /// AI suhbatdan avto-to'ldirish uchun (ixtiyoriy).
  final String? prefillQuestion;
  final String? aiSolution;
  const ArizaScreen({super.key, this.prefillQuestion, this.aiSolution});

  @override
  State<ArizaScreen> createState() => _ArizaScreenState();
}

class _ArizaScreenState extends State<ArizaScreen> {
  final _api = ApplicationsApi();
  final _queueApi = QueueApi();

  /// Qabul manzili — jonli (`GET /kiosk/reception-points`), tarmoq bo'lmasa
  /// lokal zaxira. Fuqaro **tanlamaydi**: Prezident qabulxonasi ro'yxatdan
  /// chiqarilgach bitta manzil (hokim qabuli) qoladi va u avtomatik olinadi —
  /// ekranda buni tushuntiruvchi eslatma turadi.
  ReceptionPoint? _point;
  bool _loadingRefs = true;

  final _subject = TextEditingController();
  late final TextEditingController _body = TextEditingController(text: widget.prefillQuestion ?? '');
  final List<String> _files = [];

  bool _sending = false;
  String? _number; // muvaffaqiyat — murojaat raqami
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRefs());
  }

  /// Murojaat ketadigan qabul manzili. Tarmoq bo'lmasa lokal zaxira
  /// ishlatiladi — forma baribir ochiladi va ariza yuboriladi.
  Future<void> _loadRefs() async {
    List<ReceptionPoint> points;
    try {
      final live = await _queueApi.getReceptionPoints();
      points = live.isEmpty ? AppData.receptionPoints : live;
    } catch (_) {
      points = AppData.receptionPoints;
    }
    if (!mounted) return;
    setState(() {
      // Prezident qabulxonasi murojaat uchun tanlanmaydi (2026-07-30) —
      // qolgan birinchi manzil (hokim qabuli) olinadi.
      final selectable = ReceptionPoint.selectable(points);
      _point = selectable.isEmpty ? null : selectable.first;
      _loadingRefs = false;
    });
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  /// Foto biriktirish — kamera yoki galereya. Fayl yo'llari saqlanadi va
  /// murojaat yaratilgach `POST /applications/{id}/attachments` ga yuklanadi.
  Future<void> _addFile(AppState app) async {
    final t = app.t;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(t.attachCamera),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(t.attachGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      // Sifat/o'lcham cheklovi — backend limiti 10 MB.
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1920, imageQuality: 82);
      if (picked == null || !mounted) return;
      final size = await File(picked.path).length();
      if (size > 10 * 1024 * 1024) {
        setState(() => _error = t.fileTooLarge);
        return;
      }
      setState(() {
        _files.add(picked.path);
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = t.fileFailed);
    }
  }

  Future<void> _submit(AppState app) async {
    final t = app.t;
    // Backend eng kam uzunliklarni talab qiladi (422 `string_too_short`):
    // sarlavha ≥ 3, matn ≥ 5. Fuqaro serverga bormasdan tushunarli xato oladi.
    final title = _subject.text.trim();
    final bodyText = _body.text.trim();
    if (_point == null) {
      setState(() => _error = t.fillAllRequired);
      return;
    }
    if (title.length < 3) {
      setState(() => _error = t.titleTooShort);
      return;
    }
    if (bodyText.length < 5) {
      setState(() => _error = t.bodyTooShort);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      // ⚠️ ADR-018 dedup («+1 tasdiqlayman») **ishlamaydi**: u yo'nalish
      // bo'yicha o'xshash murojaat qidirardi, formada esa yo'nalish tanlanmaydi.
      // Backend matn bo'yicha dedup qo'shsa qaytariladi.

      final result = await _api.submit(
        // Yo'nalish/masala fuqarodan so'ralmaydi — mas'ul xodim tasniflaydi
        // (backend 2026-07-30 dan `null` qabul qiladi).
        receptionTarget: _point!.target,
        title: title,
        body: bodyText,
        // Ustuvorlikni fuqaro tanlamaydi — mas'ul xodim belgilaydi.
        priority: MurojaatPriority.normal.name,
        aiSolution: widget.aiSolution,
        apiLang: app.apiLang,
      );
      // Murojaat kimga ketganini qurilmada saqlaymiz — tafsilot ekrani buni
      // server javobida maydon bo'lmasa shu nusxadan ko'rsatadi.
      await SubmissionStore.save(
        number: result.number,
        receptionTarget: _point!.target,
      );

      // Murojaat yaratilgach fayllar biriktiriladi (id shu yerдан keladi).
      if (result.id != null) {
        for (final path in _files) {
          await _api.uploadAttachment(result.id!, path);
        }
      }
      if (!mounted) return;
      setState(() {
        _sending = false;
        _number = result.number;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        // Xom JSON emas — fuqaroga tushunarli xabar.
        _error = e.statusCode == 422
            ? t.validationFailed
            : e.isUnauthorized
                ? t.sessionExpired
                : t.serverError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = t.networkError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    if (_number != null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.arizaTitle)),
        body: SafeArea(
          child: _SuccessView(
            number: _number!,
            onClose: () => Navigator.pop(context),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.arizaTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            ScreenHeader(title: t.arizaTitle, subtitle: t.arizaSubtitle, icon: Icons.edit_note),
            const SizedBox(height: 20),

            // Fuqaro na manzil, na yo'nalish tanlaydi — murojaat **hokim
            // qabuliga** ketadi va hududni backend profildan oladi. Shuning
            // uchun tanlov kartalari o'rniga bitta tushuntiruvchi eslatma.
            _staggered(0, _TargetNote(
              title: t.arizaGoesToHokim,
              text: t.arizaRoutingNote,
            )),
            const SizedBox(height: 18),

            // Mavzu + matn
            _staggered(4, _label(t.subjectLabel)),
            _staggered(4, TextField(controller: _subject, decoration: InputDecoration(hintText: t.subjectHint, prefixIcon: const Icon(Icons.title)))),
            const SizedBox(height: 14),
            _staggered(5, _label(t.detailsLabel)),
            _staggered(5, TextField(controller: _body, maxLines: 4, decoration: InputDecoration(hintText: t.detailsHint))),
            const SizedBox(height: 14),

            // Fayl biriktirish
            _staggered(6, _label(t.attachLabel)),
            _staggered(6, _FilesRow(files: _files, onAdd: () => _addFile(app), onRemove: (i) => setState(() => _files.removeAt(i)), addLabel: t.attachAdd)),
            const SizedBox(height: 14),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 22),
            // Qabul manzili yuklanmaguncha yuborib bo'lmaydi — `reception_target`
            // shundan olinadi (odatda bir soniyadan kam).
            _staggered(8, FilledButton.icon(
              onPressed: (_sending || _loadingRefs) ? null : () => _submit(app),
              icon: _sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(t.submitBtn),
            )),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  // 3D perspektiv stagger — maydonlar chuqurlikdan ko'tarilib kiradi.
  Widget _staggered(int i, Widget child) => Enter3D(
        delay: Duration(milliseconds: i * 55),
        duration: const Duration(milliseconds: 380),
        angle: 0.14,
        dy: 20,
        child: child,
      );
}

/// Murojaat qayerga ketishini tushuntiruvchi ma'lumot bloki — hudud
/// so'ralmagani sabab fuqaroda savol qolmasin.
/// Ariza qayerga ketishini tushuntiruvchi eslatma.
///
/// Fuqaro na qabul manzilini, na yo'nalishni tanlaydi — shuning uchun bu
/// yagona joy: **arizangiz hokim qabuliga boradi** (ustki qator, brend
/// ko'kida) va hudud profildan olinishi (ikkinchi qator, xiraroq).
class _TargetNote extends StatelessWidget {
  final String title;
  final String text;
  const _TargetNote({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.11),
            scheme.primary.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.14),
            ),
            child: Icon(Icons.gavel_outlined, size: 19, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: scheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilesRow extends StatelessWidget {
  final List<String> files;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final String addLabel;
  const _FilesRow({required this.files, required this.onAdd, required this.onRemove, required this.addLabel});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Biriktirilgan rasmlar — kichik ko'rinish (thumbnail) bilan.
        ...files.asMap().entries.map((e) => Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(e.value), width: 76, height: 76, fit: BoxFit.cover),
                ),
                Positioned(
                  top: -6,
                  right: -6,
                  child: Material(
                    color: Theme.of(context).colorScheme.error,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onRemove(e.key),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            )),
        OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.attach_file, size: 18), label: Text(addLabel)),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  final String number;
  final VoidCallback onClose;

  const _SuccessView({required this.number, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 3D ag'darilib kiruvchi belgi — gradientli halqa ichida
          FlipIn3D(
            duration: const Duration(milliseconds: 900),
            child: Container(
              width: 108,
              height: 108,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary, scheme.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.38),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(Icons.check_rounded, size: 56, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: Column(
              children: [
                Text(t.arizaSuccess,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)),
                const SizedBox(height: 20),
                // "Chek" — murojaat raqami
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text(t.yourAppealNumber, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                      const SizedBox(height: 4),
                      Text(number, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: scheme.primary, letterSpacing: 0.5)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(t.receiptHint, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
              ],
            ),
          ),
          const SizedBox(height: 28),
          FadeSlideIn(
            delay: const Duration(milliseconds: 350),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: FilledButton(onPressed: onClose, child: Text(t.ok)),
          ),
        ],
      ),
    );
  }
}
