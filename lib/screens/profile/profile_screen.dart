import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../api/geo_api.dart';
import '../../core/app_state.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/picker_sheet.dart';

/// Profil — shaxsiy ma'lumotlar, yashash hududi va ilova paroli.
///
/// • **Profil rasmi** — lokal funksiya: qurilmada saqlanadi, serverga
///   yuborilmaydi; asosiy ekrandagi kartada doira ichida ko'rinadi.
/// • **Hudud** — jonli geo API (`/geo/regions`, `/geo/districts`).
/// • **Parol** — qurilmadagi ilova qulfi (backend fuqaro auth'i PINFL bilan).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _geo = GeoApi();

  List<GeoPlace> _regions = const [];
  List<GeoPlace> _districts = const [];
  GeoPlace? _region;
  GeoPlace? _district;
  bool _loadingGeo = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRegions());
  }

  Future<void> _loadRegions() async {
    try {
      final list = await _geo.regions();
      if (!mounted) return;
      setState(() {
        _regions = list;
        _loadingGeo = false;
        if (list.length == 1) {
          _region = list.first;
          _loadDistricts(list.first.id);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadingGeo = false);
    }
  }

  Future<void> _loadDistricts(int regionId) async {
    try {
      final list = await _geo.districts(regionId);
      if (mounted) setState(() => _districts = list);
    } catch (_) {
      if (mounted) setState(() => _districts = const []);
    }
  }

  // ── Profil rasmi (lokal) ──────────────────────────────────────────

  Future<void> _pickAvatar(AppState app) async {
    final t = app.t;
    final source = await showModalBottomSheet<Object>(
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
            if (app.avatarPath != null)
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: Text(t.profilePhotoRemove),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    if (source == 'remove') {
      await _deleteSavedAvatar(app.avatarPath);
      if (mounted) app.setAvatar(null);
      return;
    }
    try {
      // Avatar kichik saqlanadi — xotira va eski qurilmalar uchun yengil.
      final picked = await ImagePicker().pickImage(
        source: source as ImageSource,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final saved = await _persistAvatar(picked.path, app.avatarPath);
      if (!mounted) return;
      app.setAvatar(saved);
    } catch (_) {
      if (mounted) _snack(t.fileFailed);
    }
  }

  /// ⚠️ `image_picker` faylni **vaqtinchalik keshga** qo'yadi — OS uni tozalaydi
  /// va ilova qayta ochilganda rasm yo'qoladi. Shuning uchun rasm ilovaning
  /// **doimiy** hujjatlar papkasiga ko'chiriladi.
  ///
  /// Nom har safar yangi (`avatar_<vaqt>.jpg`) — Flutter rasm keshi eski
  /// nusxani ko'rsatib qolmasin. Eskisi o'chiriladi.
  Future<String> _persistAvatar(String tempPath, String? previous) async {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final dest = '${dir.path}/avatar_$stamp.jpg';
    await File(tempPath).copy(dest);
    await _deleteSavedAvatar(previous);
    return dest;
  }

  /// Oldingi avatar faylini o'chiradi (bo'lsa).
  Future<void> _deleteSavedAvatar(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // O'chirib bo'lmasa — muhim emas, keyingi safar almashadi.
    }
  }

  // ── Hudud ─────────────────────────────────────────────────────────

  Future<void> _pickRegion(AppState app) async {
    if (_regions.isEmpty) return;
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.regionLabel,
      items: [
        for (var i = 0; i < _regions.length; i++)
          PickerItem(
            value: i,
            label: _regions[i].label(app.lang),
            icon: Icons.map_outlined,
            selected: _region == _regions[i],
          ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() {
      _region = _regions[res];
      _district = null;
      _districts = const [];
    });
    _loadDistricts(_region!.id);
  }

  Future<void> _pickDistrict(AppState app) async {
    if (_districts.isEmpty) return;
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.districtLabel,
      items: [
        for (var i = 0; i < _districts.length; i++)
          PickerItem(
            value: i,
            label: _districts[i].label(app.lang),
            icon: Icons.location_city_outlined,
            selected: _district == _districts[i],
          ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() => _district = _districts[res]);
  }

  // ── Parol ─────────────────────────────────────────────────────────

  Future<void> _changePassword(AppState app) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PasswordSheet(),
    );
    if (ok == true && mounted) _snack(app.t.passwordChanged);
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.profileTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // ── Avatar + ism ──
            FadeSlideIn(
              child: Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => _pickAvatar(app),
                      child: Stack(
                        children: [
                          ProfileAvatar(path: app.avatarPath, size: 104, name: app.userName),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: scheme.surface, width: 2.5),
                              ),
                              child: const Icon(Icons.photo_camera_rounded, size: 15, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      app.userName ?? t.guestBtn,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    if (app.pinfl != null) ...[
                      const SizedBox(height: 3),
                      Text('PINFL: ${app.pinfl}',
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),

            // ── Yashash hududi ──
            SectionLabel(t.stepAddress, icon: Icons.map_outlined),
            const SizedBox(height: 10),
            StepCard(
              step: 1,
              label: t.regionLabel,
              value: _region?.label(app.lang),
              hint: _loadingGeo ? t.loading : t.selectHint,
              icon: Icons.map_outlined,
              enabled: !_loadingGeo && _regions.isNotEmpty,
              onTap: () => _pickRegion(app),
            ),
            const SizedBox(height: 12),
            StepCard(
              step: 2,
              label: t.districtLabel,
              value: _district?.label(app.lang),
              hint: t.selectHint,
              icon: Icons.location_city_outlined,
              enabled: _districts.isNotEmpty,
              onTap: () => _pickDistrict(app),
            ),
            const SizedBox(height: 10),
            Text(
              t.geoRoutingNote,
              style: TextStyle(fontSize: 11.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.55)),
            ),
            const SizedBox(height: 26),

            // ── Xavfsizlik ──
            SectionLabel(t.passwordLabel, icon: Icons.lock_outline),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.password_rounded, color: scheme.primary, size: 21),
                ),
                title: Text(t.changePassword, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                subtitle: Text(t.passwordHintLocal, style: const TextStyle(fontSize: 11.5, height: 1.3)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _changePassword(app),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Parolni o'zgartirish oynasi — joriy parol tekshiriladi.
class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet();

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    final t = app.t;
    if (app.hasPassword && !app.checkPassword(_current.text)) {
      setState(() => _error = t.passwordWrong);
      return;
    }
    if (_next.text.length < 4) {
      setState(() => _error = t.passwordTooShort);
      return;
    }
    if (_next.text != _repeat.text) {
      setState(() => _error = t.passwordMismatch);
      return;
    }
    await app.setPassword(_next.text);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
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
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: Text(t.changePassword, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 18),
            if (app.hasPassword) ...[
              TextField(
                controller: _current,
                obscureText: true,
                decoration: InputDecoration(hintText: t.passwordCurrent, prefixIcon: const Icon(Icons.lock_outline)),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _next,
              obscureText: true,
              decoration: InputDecoration(hintText: t.passwordNew, prefixIcon: const Icon(Icons.lock_reset_outlined)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _repeat,
              obscureText: true,
              decoration: InputDecoration(
                hintText: t.passwordRepeat,
                prefixIcon: const Icon(Icons.check_circle_outline),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _save(app),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(t.save),
            ),
          ],
        ),
      ),
    );
  }
}
