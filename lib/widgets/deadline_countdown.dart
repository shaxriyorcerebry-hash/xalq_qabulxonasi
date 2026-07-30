import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../models/models.dart';

/// ADR-018 — deadline'gacha qolgan vaqtni **jonli** ko'rsatadi.
///
/// Kommunal kategoriyalarda SLA daqiqalarda (gaz 120 daq), shuning uchun
/// "3 kun qoldi" yetarli emas — soat/daqiqa aniqligi kerak. Muddat o'tsa
/// qizil "muddati o'tgan" ko'rinishiga o'tadi (TZ §4.2 OVERDUE bayrog'i).
class DeadlineCountdown extends StatefulWidget {
  final Murojaat murojaat;

  /// Ro'yxatdagi ixcham ko'rinish (bir qator) yoki tafsilotdagi to'liq panel.
  final bool compact;

  const DeadlineCountdown({super.key, required this.murojaat, this.compact = false});

  @override
  State<DeadlineCountdown> createState() => _DeadlineCountdownState();
}

class _DeadlineCountdownState extends State<DeadlineCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant DeadlineCountdown old) {
    super.didUpdateWidget(old);
    if (old.murojaat.deadline != widget.murojaat.deadline) _restartTimer();
  }

  /// 1 soatdan kam qolganda sekundlab, aks holda daqiqada bir marta —
  /// keraksiz rebuild qilmaslik uchun.
  void _restartTimer() {
    _timer?.cancel();
    final m = widget.murojaat;
    if (m.deadline == null || !m.isOpen) return;

    final fast = (m.timeLeft ?? Duration.zero).inHours.abs() < 1;
    _timer = Timer.periodic(fast ? const Duration(seconds: 1) : const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() {});
      // Bir soat chegarasidan o'tganda tiklash tezligini qayta hisoblaymiz.
      final nowFast = (widget.murojaat.timeLeft ?? Duration.zero).inHours.abs() < 1;
      if (nowFast != fast) _restartTimer();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// "2 kun 4 soat" · "1 soat 05 daq" · "12 daq" · "45 son"
  String _format(Duration d, Tr t) {
    final a = d.abs();
    if (a.inDays >= 1) {
      final h = a.inHours % 24;
      return h > 0 ? '${a.inDays} ${t.unitDay} $h ${t.unitHour}' : '${a.inDays} ${t.unitDay}';
    }
    if (a.inHours >= 1) {
      final m = a.inMinutes % 60;
      return '${a.inHours} ${t.unitHour} ${m.toString().padLeft(2, '0')} ${t.unitMin}';
    }
    if (a.inMinutes >= 1) return '${a.inMinutes} ${t.unitMin}';
    return '${a.inSeconds} ${t.unitSec}';
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.murojaat;
    if (m.deadline == null || !m.isOpen) return const SizedBox.shrink();

    final t = context.watch<AppState>().t;
    final scheme = Theme.of(context).colorScheme;

    final left = m.timeLeft!;
    final overdue = left.isNegative;
    // Oxirgi soat — sariq ogohlantirish (backend 80% da xodimga eslatma yuboradi).
    final color = overdue
        ? scheme.error
        : (left.inMinutes < 60 ? const Color(0xFFD79412) : const Color(0xFF1E8E5F));
    final icon = overdue ? Icons.warning_amber_rounded : Icons.schedule;

    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '${overdue ? t.overdueBy : t.timeLeftLabel}: ${_format(left, t)}',
            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  overdue ? t.overdueTitle : t.deadlineTitle,
                  style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.65)),
                ),
                const SizedBox(height: 2),
                Text(
                  _format(left, t),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
