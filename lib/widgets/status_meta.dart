import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../models/models.dart';

/// Statusга oid rang + matn + ikonka (talon va murojaat uchun umumiy).
class StatusMeta {
  final Color color;
  final String label;
  final IconData icon;
  const StatusMeta(this.color, this.label, this.icon);

  static const _blue = Color(0xFF1E5FBF);
  static const _green = Color(0xFF1E9E6A);
  static const _amber = Color(0xFFE0A81E);
  static const _grey = Color(0xFF7A8798);
  static const _red = Color(0xFFD24B4B);
  static const _indigo = Color(0xFF5A56C7);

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

  /// Ustuvorlik rangi + matn.
  static StatusMeta priority(MurojaatPriority p, Tr t) {
    switch (p) {
      case MurojaatPriority.normal:
        return StatusMeta(_grey, t.prNormal, Icons.remove);
      case MurojaatPriority.urgent:
        return StatusMeta(_amber, t.prUrgent, Icons.priority_high);
      case MurojaatPriority.critical:
        return StatusMeta(_red, t.prCritical, Icons.warning_amber_rounded);
    }
  }
}
