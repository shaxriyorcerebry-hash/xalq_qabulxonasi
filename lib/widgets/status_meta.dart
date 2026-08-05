import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../models/models.dart';

/// Statusга oid rang + matn + ikonka (talon va murojaat uchun umumiy).
class StatusMeta {
  final Color color;
  final String label;
  final IconData icon;
  const StatusMeta(this.color, this.label, this.icon);

  // Status ranglari brend ko'ki + uchta signal bilan cheklangan —
  // dekorativ palitra yo'q (rasmiy platforma uslubi).
  static const _blue = Color(0xFF1E5FBF);
  static const _green = Color(0xFF1E8E5F);
  static const _amber = Color(0xFFD79412);
  static const _grey = Color(0xFF7A8798);
  static const _red = Color(0xFFC94A4A);
  static const _indigo = Color(0xFF0E3A6B);

  static StatusMeta ticket(TicketStatus s, Tr t) {
    switch (s) {
      case TicketStatus.issued:
        return StatusMeta(_blue, t.statusWaiting, Icons.hourglass_bottom);
      case TicketStatus.called:
        return StatusMeta(_green, t.statusCalling, Icons.campaign);
      case TicketStatus.checkedIn:
        return StatusMeta(_amber, t.statusCheckedIn, Icons.how_to_reg);
      case TicketStatus.inService:
        return StatusMeta(_amber, t.statusServing, Icons.meeting_room);
      case TicketStatus.completed:
        return StatusMeta(_grey, t.statusDone, Icons.check_circle);
      case TicketStatus.cancelled:
        return StatusMeta(_red, t.statusCancelled, Icons.cancel);
      case TicketStatus.skipped:
        return StatusMeta(_grey, t.statusSkipped, Icons.skip_next);
    }
  }

  static StatusMeta murojaat(MurojaatStatus s, Tr t) {
    switch (s) {
      case MurojaatStatus.yangi:
        return StatusMeta(_blue, t.mStNew, Icons.fiber_new);
      case MurojaatStatus.biriktirilmagan:
        return StatusMeta(_grey, t.mStUnassigned, Icons.help_outline);
      case MurojaatStatus.biriktirildi:
        return StatusMeta(_blue, t.mStAssigned, Icons.assignment_ind_outlined);
      case MurojaatStatus.korilmoqda:
        return StatusMeta(_amber, t.mStInReview, Icons.visibility_outlined);
      case MurojaatStatus.jarayonda:
        return StatusMeta(_amber, t.mStInProgress, Icons.autorenew);
      case MurojaatStatus.malumotKutilmoqda:
        return StatusMeta(_amber, t.mStPendingInfo, Icons.contact_support_outlined);
      case MurojaatStatus.yonaltirildi:
        return StatusMeta(_indigo, t.mStForwarded, Icons.alt_route);
      case MurojaatStatus.bajarildi:
        return StatusMeta(_green, t.mStCompleted, Icons.verified_outlined);
      case MurojaatStatus.yopildi:
        return StatusMeta(_grey, t.mStClosed, Icons.check_circle);
      case MurojaatStatus.qaytaOchildi:
        return StatusMeta(_red, t.mStReopened, Icons.restart_alt);
      case MurojaatStatus.radEtildi:
        return StatusMeta(_red, t.mStRejected, Icons.block);
      case MurojaatStatus.bekorQilindi:
        return StatusMeta(_grey, t.mStCancelled, Icons.cancel_outlined);
    }
  }

}

/// Ariza yo'lining soddalashtirilgan **3 holati** (Jarayon · Biriktirilgan ·
/// Yakunlagan) + terminal (Rad etildi / Bekor qilindi). Banner, ro'yxat
/// kartasi va stepper — hammasi shu bir manbadan foydalanadi.
class PathStatus {
  final String label;
  final Color color;
  final IconData icon;
  const PathStatus(this.label, this.color, this.icon);

  static const _green = Color(0xFF1E8E5F);
  static const _amber = Color(0xFFD79412);
  static const _grey = Color(0xFF7A8798);
  static const _red = Color(0xFFC94A4A);

  factory PathStatus.of(MurojaatStatus s, Tr t) {
    switch (s) {
      case MurojaatStatus.yonaltirildi:
        return PathStatus(t.pathStep2, _green, Icons.link_rounded);
      case MurojaatStatus.bajarildi:
      case MurojaatStatus.yopildi:
        return PathStatus(t.pathStep3, _green, Icons.verified_outlined);
      case MurojaatStatus.radEtildi:
        return PathStatus(t.mStRejected, _red, Icons.block);
      case MurojaatStatus.bekorQilindi:
        return PathStatus(t.mStCancelled, _grey, Icons.cancel_outlined);
      default:
        // yangi · biriktirilmagan · biriktirildi · korilmoqda · jarayonda ·
        // malumotKutilmoqda · qaytaOchildi — hammasi «Jarayon».
        return PathStatus(t.pathStep1, _amber, Icons.autorenew);
    }
  }
}

/// Kartaning **tepasiga yopishgan** status tab — tepa burchaklar to'g'ri,
/// pastki yumaloq (huddi «Jonli» kabi). Karta `ClipRRect` ichida, `Stack`da
/// `Positioned(top: 0, right: …)` bilan joylashtiriladi.
class StatusTab extends StatelessWidget {
  final PathStatus status;
  const StatusTab(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
      decoration: BoxDecoration(
        color: status.color,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(status.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
        ],
      ),
    );
  }
}
