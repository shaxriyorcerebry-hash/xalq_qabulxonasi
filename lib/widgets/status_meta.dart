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
