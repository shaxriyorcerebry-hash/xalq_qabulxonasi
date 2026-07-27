import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/auth_api.dart';
import '../../api/geo_api.dart';
import '../../core/app_state.dart';
import '../../core/validators.dart';

/// Ro'yxatdan o'tish sehrgari (2026-07-26) — 4 bosqich:
///  1. JSHSHIR tasdiqlash (`/auth/pinfl/validate` → tug'ilgan sana/jins)
///  2. Shaxsiy ma'lumot (F.I.Sh + telefon ixtiyoriy)
///  3. Yashash manzili — **jonli geo API** (`/geo/regions`, `/geo/districts`)
///  4. Tasdiqlash → `/auth/register` → darhol JWT (OTP yo'q, ADR-021)
///
/// Online murojaat register'da tanlangan **tumanga** yo'naltiriladi.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _stepCount = 4;
  final _page = PageController();
  int _step = 0;

  // 1-bosqich — JSHSHIR
  final _pinfl = TextEditingController();
  PinflCheck? _check;
  bool _checking = false;
  String? _pinflErr;

  // 2-bosqich — shaxsiy + ilova paroli
  final _fio = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  String? _fioErr;
  String? _phoneErr;
  String? _passErr;
  bool _obscure = true;

  // 3-bosqich — manzil (jonli)
  final _geo = GeoApi();
  List<GeoPlace> _regions = const [];
  List<GeoPlace> _districts = const [];
  GeoPlace? _region;
  GeoPlace? _district;
  bool _loadingRegions = false;
  bool _loadingDistricts = false;
  String? _geoErr;

  bool _submitting = false;

  @override
  void dispose() {
    _page.dispose();
    _pinfl.dispose();
    _fio.dispose();
    _phone.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  // ── Bosqich navigatsiyasi ─────────────────────────────────────────
  void _goTo(int step) {
    setState(() => _step = step);
    _page.animateToPage(step, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  bool _canAdvance() {
    switch (_step) {
      case 0:
        return _check != null && _check!.valid && !_check!.alreadyRegistered;
      case 1:
        return _fio.text.trim().length >= 3 &&
            (_phone.text.trim().isEmpty || Validators.isValidPhone(_phone.text.trim())) &&
            _pass.text.length >= 4 &&
            _pass.text == _pass2.text;
      case 2:
        return _region != null && _district != null;
      default:
        return true;
    }
  }

  Future<void> _next(AppState app) async {
    if (_step == 1) {
      // Telefon xatosini bosqichdan chiqishda ko'rsatamiz.
      final phone = _phone.text.trim();
      setState(() {
        _fioErr = _fio.text.trim().length >= 3 ? null : app.t.fillRequired;
        _phoneErr = (phone.isEmpty || Validators.isValidPhone(phone)) ? null : app.t.phoneInvalid;
        _passErr = _pass.text.length < 4
            ? app.t.passwordTooShort
            : (_pass.text != _pass2.text ? app.t.passwordMismatch : null);
      });
      if (_fioErr != null || _phoneErr != null || _passErr != null) return;
    }
    if (_step < _stepCount - 1) {
      _goTo(_step + 1);
      if (_step == 2 && _regions.isEmpty) _loadRegions(app);
    } else {
      _submit(app);
    }
  }

  // ── 1-bosqich: JSHSHIR tekshirish ─────────────────────────────────
  Future<void> _verifyPinfl(AppState app) async {
    final t = app.t;
    final pinfl = _pinfl.text.trim();
    if (!Validators.isValidPinfl(pinfl)) {
      setState(() => _pinflErr = t.pinflChecksumInvalid);
      return;
    }
    setState(() {
      _checking = true;
      _pinflErr = null;
    });
    try {
      final c = await AuthApi().validatePinfl(pinfl);
      if (!mounted) return;
      setState(() {
        _checking = false;
        _check = c;
      });
      if (!c.valid) {
        setState(() => _pinflErr = t.pinflChecksumInvalid);
      } else if (c.alreadyRegistered) {
        _showAlreadyRegistered(app);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _pinflErr = e.statusCode == 422
            ? t.pinflChecksumInvalid
            : e.isRateLimited
                ? t.rateLimited
                : t.networkError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _pinflErr = t.networkError;
      });
    }
  }

  Future<void> _showAlreadyRegistered(AppState app) async {
    final t = app.t;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.alreadyRegTitle),
        content: Text(t.alreadyRegBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.goToLogin)),
        ],
      ),
    );
    if (go == true && mounted) Navigator.pop(context); // login sahifasiga qaytamiz
  }

  // ── 3-bosqich: jonli geo ──────────────────────────────────────────
  Future<void> _loadRegions(AppState app) async {
    setState(() {
      _loadingRegions = true;
      _geoErr = null;
    });
    try {
      final r = await _geo.regions();
      if (!mounted) return;
      setState(() {
        _regions = r;
        _loadingRegions = false;
        // Bitta viloyat bo'lsa avtomatik tanlaymiz.
        if (r.length == 1) {
          _region = r.first;
          _loadDistricts(r.first.id);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingRegions = false;
        _geoErr = app.t.geoLoadError;
      });
    }
  }

  Future<void> _loadDistricts(int regionId) async {
    setState(() {
      _loadingDistricts = true;
      _districts = const [];
      _district = null;
    });
    try {
      final d = await _geo.districts(regionId);
      if (!mounted) return;
      setState(() {
        _districts = d;
        _loadingDistricts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingDistricts = false;
        _geoErr = context.read<AppState>().t.geoLoadError;
      });
    }
  }

  // ── 4-bosqich: yuborish ───────────────────────────────────────────
  Future<void> _submit(AppState app) async {
    final t = app.t;
    setState(() => _submitting = true);
    try {
      final r = await AuthApi().register(
        pinfl: _pinfl.text.trim(),
        name: _fio.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        regionId: _region!.id,
        districtId: _district!.id,
        preferredLanguage: app.apiLang,
      );
      // Ilova qulfi paroli shu qurilmada saqlanadi.
      await app.setPassword(_pass.text);
      if (!mounted) return;
      app.login(pinfl: _pinfl.text.trim(), name: r.name ?? _fio.text.trim(), token: r.accessToken, refreshToken: r.refreshToken);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      if (e.statusCode == 409) {
        _showAlreadyRegistered(app);
      } else {
        _snack(e.isRateLimited ? t.rateLimited : t.networkError);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(t.networkError);
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final titles = [t.stepIdentity, t.stepPersonal, t.stepAddress, t.stepConfirm];

    return Scaffold(
      appBar: AppBar(
        title: Text(t.registerTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _step == 0 ? () => Navigator.pop(context) : () => _goTo(_step - 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _Stepper(step: _step, total: _stepCount, title: titles[_step], stepOf: t.stepOf(_step + 1, _stepCount)),
            Expanded(
              child: PageView(
                controller: _page,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _stepIdentity(app),
                  _stepPersonal(app),
                  _stepAddress(app),
                  _stepConfirm(app),
                ],
              ),
            ),
            _bottomBar(app),
          ],
        ),
      ),
    );
  }

  // ── 1-bosqich UI ──────────────────────────────────────────────────
  Widget _stepIdentity(AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final verified = _check != null && _check!.valid && !_check!.alreadyRegistered;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Text(t.pinflStepHint, style: TextStyle(fontSize: 13.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.7))),
        const SizedBox(height: 18),
        _label(t.pinflLabel),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _pinfl,
                keyboardType: TextInputType.number,
                maxLength: 14,
                enabled: !verified,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_pinflErr != null || _check != null) setState(() { _pinflErr = null; _check = null; });
                },
                decoration: InputDecoration(
                  counterText: '',
                  hintText: t.pinflHint,
                  prefixIcon: const Icon(Icons.badge_outlined),
                  errorText: _pinflErr,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: (_checking || verified) ? null : () => _verifyPinfl(app),
                child: _checking
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                    : Text(t.pinflCheckBtn),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: verified ? _verifiedCard(app) : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _verifiedCard(AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final gender = _check?.gender == 'female' ? t.genderFemale : _check?.gender == 'male' ? t.genderMale : null;
    return Container(
      key: const ValueKey('verified'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.verified_rounded, color: Colors.green, size: 22),
            const SizedBox(width: 8),
            Text(t.pinflVerified, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.green)),
          ]),
          if (_check?.birthDate != null || gender != null) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 8, children: [
              if (_check?.birthDate != null) _chip(Icons.cake_outlined, t.birthDateLabel, _check!.birthDate!, scheme),
              if (gender != null) _chip(Icons.wc_outlined, t.genderLabel, gender, scheme),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, String value, ColorScheme scheme) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: scheme.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: 6),
          Text('$label: ', style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      );

  // ── 2-bosqich UI ──────────────────────────────────────────────────
  Widget _stepPersonal(AppState app) {
    final t = app.t;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        _label(t.fioLabel),
        TextField(
          controller: _fio,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) { if (_fioErr != null) setState(() => _fioErr = null); },
          decoration: InputDecoration(hintText: t.fioHint, prefixIcon: const Icon(Icons.person_outline), errorText: _fioErr),
        ),
        const SizedBox(height: 16),
        _label(t.phoneOptionalLabel),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          onChanged: (_) { if (_phoneErr != null) setState(() => _phoneErr = null); },
          decoration: InputDecoration(hintText: t.phoneHint, prefixIcon: const Icon(Icons.phone_outlined), errorText: _phoneErr),
        ),
        const SizedBox(height: 20),

        // Ilova qulfi paroli — qurilmada saqlanadi (serverga yuborilmaydi).
        _label(t.passwordLabel),
        TextField(
          controller: _pass,
          obscureText: _obscure,
          onChanged: (_) { if (_passErr != null) setState(() => _passErr = null); },
          decoration: InputDecoration(
            hintText: t.passwordHint,
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pass2,
          obscureText: _obscure,
          onChanged: (_) { if (_passErr != null) setState(() => _passErr = null); },
          decoration: InputDecoration(
            hintText: t.passwordRepeat,
            prefixIcon: const Icon(Icons.lock_reset_outlined),
            errorText: _passErr,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.passwordHintLocal,
          style: TextStyle(fontSize: 11.5, height: 1.35, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55)),
        ),
      ],
    );
  }

  // ── 3-bosqich UI ──────────────────────────────────────────────────
  Widget _stepAddress(AppState app) {
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    if (_geoErr != null && _regions.isEmpty) {
      return _geoErrorView(app);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            Icon(Icons.info_outline, size: 20, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(t.geoRoutingNote, style: TextStyle(fontSize: 12.8, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.8)))),
          ]),
        ),
        const SizedBox(height: 18),
        _label(t.regionLabel),
        _loadingRegions
            ? const _FieldLoader()
            : DropdownButtonFormField<GeoPlace>(
                initialValue: _region,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.map_outlined)),
                hint: Text(t.selectHint),
                items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r.label(lang), overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _region = v);
                  _loadDistricts(v.id);
                },
              ),
        const SizedBox(height: 16),
        _label(t.districtLabel),
        _loadingDistricts
            ? const _FieldLoader()
            : DropdownButtonFormField<GeoPlace>(
                initialValue: _district,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city_outlined)),
                hint: Text(t.selectHint),
                items: _districts.map((d) => DropdownMenuItem(value: d, child: Text(d.label(lang), overflow: TextOverflow.ellipsis))).toList(),
                onChanged: _districts.isEmpty ? null : (v) => setState(() => _district = v),
              ),
      ],
    );
  }

  Widget _geoErrorView(AppState app) {
    final t = app.t;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: Theme.of(context).colorScheme.error.withValues(alpha: 0.7)),
          const SizedBox(height: 14),
          Text(t.geoLoadError, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4)),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: () => _loadRegions(app), icon: const Icon(Icons.refresh), label: Text(t.retry)),
        ]),
      ),
    );
  }

  // ── 4-bosqich UI (tasdiqlash) ─────────────────────────────────────
  Widget _stepConfirm(AppState app) {
    final t = app.t;
    final lang = app.lang;
    final gender = _check?.gender == 'female' ? t.genderFemale : _check?.gender == 'male' ? t.genderMale : '—';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Text(t.reviewTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        _reviewRow(Icons.badge_outlined, t.pinflLabel, _pinfl.text.trim()),
        _reviewRow(Icons.person_outline, t.fioLabel, _fio.text.trim()),
        _reviewRow(Icons.phone_outlined, t.phoneOptionalLabel, _phone.text.trim().isEmpty ? '—' : _phone.text.trim()),
        if (_check?.birthDate != null) _reviewRow(Icons.cake_outlined, t.birthDateLabel, _check!.birthDate!),
        _reviewRow(Icons.wc_outlined, t.genderLabel, gender),
        _reviewRow(Icons.map_outlined, t.regionLabel, _region?.label(lang) ?? '—'),
        _reviewRow(Icons.location_city_outlined, t.districtLabel, _district?.label(lang) ?? '—'),
      ],
    );
  }

  Widget _reviewRow(IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.55))),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  // ── Pastki tugma paneli ───────────────────────────────────────────
  Widget _bottomBar(AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isLast = _step == _stepCount - 1;
    final enabled = _canAdvance() && !_submitting;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -3))],
      ),
      child: Row(children: [
        if (_step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: _submitting ? null : () => _goTo(_step - 1),
              child: Text(t.back),
            ),
          ),
        if (_step > 0) const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: enabled ? () => _next(app) : null,
            icon: _submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : Icon(isLast ? Icons.check_rounded : Icons.arrow_forward, size: 20),
            label: Text(isLast ? t.submitRegister : t.continueBtn),
          ),
        ),
      ]),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}

/// Yuqoridagi bosqich indikatori — to'ldirilgan chiziqlar + sarlavha + "1 / 4".
class _Stepper extends StatelessWidget {
  final int step;
  final int total;
  final String title;
  final String stepOf;
  const _Stepper({required this.step, required this.total, required this.title, required this.stepOf});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(total, (i) {
              final done = i <= step;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 5,
                  margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: done ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(stepOf, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.5))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dropdown yuklanayotganda o'rniga ko'rsatiladigan skeleton.
class _FieldLoader extends StatelessWidget {
  const _FieldLoader();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
        const SizedBox(width: 14),
        Text(context.read<AppState>().t.loading, style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6))),
      ]),
    );
  }
}
