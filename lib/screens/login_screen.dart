import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../data/app_data.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isDark = app.isDark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppColors.navyDeep, AppColors.darkBg]
                : [AppColors.navy, AppColors.blue],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // ── Yuqori qism: logo + til ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Theme(
                                data: Theme.of(context).copyWith(brightness: Brightness.dark),
                                child: const _GlassLangSwitch(),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        const BrandLogo(size: 88),
                        const SizedBox(height: 20),
                        Text(
                          AppConfig.orgShort,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            t.orgFullName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // ── Pastki karta: forma ──
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.loginWelcome,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t.loginSubtitle,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: scheme.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(t.phoneLabel, style: _labelStyle(scheme)),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _phone,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(
                                  hintText: t.phoneHint,
                                  prefixIcon: const Icon(Icons.phone_outlined),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(t.passwordLabel, style: _labelStyle(scheme)),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _password,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  hintText: t.passwordHint,
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _remember,
                                    onChanged: (v) => setState(() => _remember = v ?? false),
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  const SizedBox(width: 2),
                                  Flexible(
                                    child: Text(
                                      t.rememberMe,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.75)),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () {},
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                                    child: Text(t.forgotPassword, style: const TextStyle(fontSize: 13)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: () => app.login(name: _phone.text.trim().isEmpty ? null : _phone.text.trim()),
                                child: Text(t.loginBtn),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => app.loginAsGuest(),
                                icon: const Icon(Icons.person_outline, size: 20),
                                label: Text(t.guestBtn),
                              ),
                              const SizedBox(height: 16),
                              Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(t.noAccount, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
                                    TextButton(
                                      onPressed: () {},
                                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                                      child: Text(t.register, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  TextStyle _labelStyle(ColorScheme scheme) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface.withValues(alpha: 0.8),
      );
}

/// Login fonidagi shishasimon til tanlagich.
class _GlassLangSwitch extends StatelessWidget {
  const _GlassLangSwitch();

  @override
  Widget build(BuildContext context) {
    // LanguageSwitch ranglarni scheme'dan oladi; login fonida oq ustida
    // ko'rinishi uchun yengil konteynerga o'raymiz.
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const LanguageSwitch(compact: true),
    );
  }
}
