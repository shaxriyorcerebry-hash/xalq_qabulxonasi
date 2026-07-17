import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../data/app_data.dart';
import '../../widgets/common.dart';

enum InfoPage { qabul, jadval, bolimlar, xizmatlar, faq, contact }

class InfoPageScreen extends StatelessWidget {
  final InfoPage page;
  const InfoPageScreen({super.key, required this.page});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;

    final titles = {
      InfoPage.qabul: t.drawerQabul,
      InfoPage.jadval: t.drawerJadval,
      InfoPage.bolimlar: t.drawerBolimlar,
      InfoPage.xizmatlar: t.drawerXizmatlar,
      InfoPage.faq: t.drawerFaq,
      InfoPage.contact: t.drawerContact,
    };

    return Scaffold(
      appBar: AppBar(title: Text(titles[page]!)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [_body(context, app)],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppState app) {
    switch (page) {
      case InfoPage.qabul:
        return _QabulBody(app);
      case InfoPage.jadval:
        return _JadvalBody(app);
      case InfoPage.bolimlar:
        return _BolimlarBody(app);
      case InfoPage.xizmatlar:
        return _XizmatlarBody(app);
      case InfoPage.faq:
        return _FaqBody(app);
      case InfoPage.contact:
        return _ContactBody(app);
    }
  }
}

// ── Umumiy karta konteyner ──────────────────────────────────────────
class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: padding, child: child));
}

// ── Qabul tartibi ───────────────────────────────────────────────────
class _QabulBody extends StatelessWidget {
  final AppState app;
  const _QabulBody(this.app);

  @override
  Widget build(BuildContext context) {
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final steps = AppData.qabulSteps[lang]!;
    final docs = AppData.qabulDocs[lang]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(t.stepsTitle, icon: Icons.route_outlined),
        _Panel(
          child: Column(
            children: List.generate(steps.length, (i) {
              return Padding(
                padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(steps[i], style: const TextStyle(fontSize: 14.5, height: 1.35)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        SectionLabel(t.docsTitle, icon: Icons.description_outlined),
        _Panel(
          child: Column(
            children: docs.map((d) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline, size: 20, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(child: Text(d, style: const TextStyle(fontSize: 14, height: 1.35))),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── Jadval ──────────────────────────────────────────────────────────
class _JadvalBody extends StatelessWidget {
  final AppState app;
  const _JadvalBody(this.app);

  @override
  Widget build(BuildContext context) {
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(t.workHoursTitle, icon: Icons.access_time),
        _Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: AppData.workRows[lang]!.map((row) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Expanded(child: Text(row[0], style: const TextStyle(fontSize: 14))),
                    Text(row[1], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.primary)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        SectionLabel(t.receptionTitle, icon: Icons.event_available_outlined),
        _Panel(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: AppData.jadval[lang]!.map((row) {
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 5),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row[0], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(row[1], style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(row[2], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: scheme.primary)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── Bo'limlar ───────────────────────────────────────────────────────
class _BolimlarBody extends StatelessWidget {
  final AppState app;
  const _BolimlarBody(this.app);

  @override
  Widget build(BuildContext context) {
    final lang = app.lang;
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: AppData.bolimlar[lang]!.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(row[0], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('${t.colRoom} ${row[2]}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _kv(context, Icons.person_outline, t.colResp, row[1]),
                const SizedBox(height: 8),
                _kv(context, Icons.phone_outlined, t.colPhone, row[3]),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _kv(BuildContext context, IconData icon, String k, String v) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.onSurface.withValues(alpha: 0.5)),
        const SizedBox(width: 10),
        Text('$k:', style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
        const SizedBox(width: 6),
        Text(v, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ── Xizmatlar ───────────────────────────────────────────────────────
class _XizmatlarBody extends StatelessWidget {
  final AppState app;
  const _XizmatlarBody(this.app);

  @override
  Widget build(BuildContext context) {
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: AppData.xizmatlar[lang]!.asMap().entries.map((e) {
        final row = e.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _Panel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.check_rounded, color: scheme.secondary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row[0], style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(row[1], style: TextStyle(fontSize: 13, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.65))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── FAQ (akkordeon) ─────────────────────────────────────────────────
class _FaqBody extends StatefulWidget {
  final AppState app;
  const _FaqBody(this.app);
  @override
  State<_FaqBody> createState() => _FaqBodyState();
}

class _FaqBodyState extends State<_FaqBody> {
  int _open = -1;

  @override
  Widget build(BuildContext context) {
    final lang = widget.app.lang;
    final scheme = Theme.of(context).colorScheme;
    final items = AppData.faq[lang]!;

    return Column(
      children: List.generate(items.length, (i) {
        final open = _open == i;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => _open = open ? -1 : i),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(child: Text(items[i][0], style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700))),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(Icons.keyboard_arrow_down, color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(items[i][1], style: TextStyle(fontSize: 13.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.7))),
                    ),
                  ),
                  crossFadeState: open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

// ── Bog'lanish ──────────────────────────────────────────────────────
class _ContactBody extends StatelessWidget {
  final AppState app;
  const _ContactBody(this.app);

  @override
  Widget build(BuildContext context) {
    final t = app.t;
    return Column(
      children: [
        _row(context, Icons.place_outlined, t.addressLabel, AppConfig.address),
        _row(context, Icons.phone_outlined, t.phoneLabel2, AppConfig.phone),
        _row(context, Icons.support_agent_outlined, t.trustPhoneLabel, AppConfig.trustPhone),
        _row(context, Icons.mail_outline, t.emailLabel, AppConfig.email),
        _row(context, Icons.access_time, t.workHoursLabel, '09:00 – 18:00'),
      ],
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Panel(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: scheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                  const SizedBox(height: 3),
                  Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
