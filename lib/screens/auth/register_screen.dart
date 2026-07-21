import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/auth_api.dart';
import '../../core/l10n.dart';
import '../../core/app_state.dart';
import '../../core/validators.dart';
import '../../data/app_data.dart';
import '../../widgets/common.dart';

/// Ro'yxatdan o'tish (TZ §3) — JSHSHIR + F.I.Sh + telefon + hudud kaskad.
/// Kod tasdiqlash bosqichi yo'q (qaror 2026-07-20).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _pinfl = TextEditingController();
  final _fio = TextEditingController();
  final _phone = TextEditingController();
  Region? _region;
  District? _district;
  String? _mahalla;

  String? _pinflErr;
  String? _fioErr;
  String? _phoneErr;
  String? _geoErr;

  @override
  void dispose() {
    _pinfl.dispose();
    _fio.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// ADR-021 — bitta forma → `POST /auth/register` → darhol JWT (OTP yo'q).
  Future<void> _continue(AppState app) async {
    final t = app.t;
    setState(() {
      _pinflErr = Validators.isValidPinfl(_pinfl.text.trim()) ? null : t.pinflChecksumInvalid;
      _fioErr = _fio.text.trim().length >= 3 ? null : t.fillRequired;
      _phoneErr = Validators.isValidPhone(_phone.text.trim()) ? null : t.phoneInvalid;
      _geoErr = (_region != null && _district != null) ? null : t.fillAllRequired;
    });
    if (_pinflErr != null || _fioErr != null || _phoneErr != null || _geoErr != null) return;

    final pinfl = _pinfl.text.trim();
    final name = _fio.text.trim();
    setState(() => _busy = true);
    try {
      final r = await AuthApi().register(
        pinfl: pinfl,
        name: name,
        phone: _phone.text.trim(),
        region: _region!.name[Lang.uz]!,
        district: _district!.name[Lang.uz]!,
        mahalla: _mahalla,
      );
      if (!mounted) return;
      app.login(pinfl: pinfl, name: r.name ?? name, token: r.accessToken, refreshToken: r.refreshToken);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // 409 — PINFL allaqachon ro'yxatda: login oqimiga qaytamiz.
        _pinflErr = e.statusCode == 409
            ? t.alreadyRegistered
            : e.isRateLimited
                ? t.rateLimited
                : t.networkError;
      });
      if (e.statusCode == 409) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _pinflErr = t.networkError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final districts = _region?.districts ?? const <District>[];
    final mahallas = _district?.mahallas ?? const <String>[];

    return Scaffold(
      appBar: AppBar(title: Text(t.registerTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            ScreenHeader(title: t.registerTitle, subtitle: t.registerSubtitle, icon: Icons.app_registration),
            const SizedBox(height: 20),

            _label(t.pinflLabel),
            TextField(
              controller: _pinfl,
              keyboardType: TextInputType.number,
              maxLength: 14,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) {
                if (_pinflErr != null) setState(() => _pinflErr = null);
              },
              decoration: InputDecoration(counterText: '', hintText: t.pinflHint, prefixIcon: const Icon(Icons.badge_outlined), errorText: _pinflErr),
            ),
            const SizedBox(height: 14),

            _label(t.fioLabel),
            TextField(
              controller: _fio,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (_fioErr != null) setState(() => _fioErr = null);
              },
              decoration: InputDecoration(hintText: t.fioHint, prefixIcon: const Icon(Icons.person_outline), errorText: _fioErr),
            ),
            const SizedBox(height: 14),

            _label(t.phoneLabel),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              onChanged: (_) {
                if (_phoneErr != null) setState(() => _phoneErr = null);
              },
              decoration: InputDecoration(hintText: t.phoneHint, prefixIcon: const Icon(Icons.phone_outlined), errorText: _phoneErr),
            ),
            const SizedBox(height: 14),

            _label(t.regionLabel),
            DropdownButtonFormField<Region>(
              initialValue: _region,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.map_outlined)),
              hint: Text(t.selectHint),
              items: AppData.regions.map((r) => DropdownMenuItem(value: r, child: Text(r.name[lang]!, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() {
                _region = v;
                _district = null;
                _mahalla = null;
                _geoErr = null;
              }),
            ),
            const SizedBox(height: 14),
            _label(t.districtLabel),
            DropdownButtonFormField<District>(
              initialValue: _district,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city_outlined)),
              hint: Text(t.selectHint),
              items: districts.map((d) => DropdownMenuItem(value: d, child: Text(d.name[lang]!, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: districts.isEmpty ? null : (v) => setState(() {
                    _district = v;
                    _mahalla = null;
                    _geoErr = null;
                  }),
            ),
            const SizedBox(height: 14),
            _label(t.mahallaLabel),
            DropdownButtonFormField<String>(
              initialValue: _mahalla,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.holiday_village_outlined)),
              hint: Text(t.selectHint),
              items: mahallas.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: mahallas.isEmpty ? null : (v) => setState(() => _mahalla = v),
            ),
            if (_geoErr != null) ...[
              const SizedBox(height: 8),
              Text(_geoErr!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5)),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : () => _continue(app),
              icon: const Icon(Icons.arrow_forward, size: 20),
              label: Text(t.continueBtn),
            ),
            const SizedBox(height: 16),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t.haveAccount, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(t.loginLink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}
