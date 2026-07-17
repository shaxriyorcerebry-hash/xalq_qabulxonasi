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
        return StatusMeta(_blue, t.mStatusYangi, Icons.fiber_new);
      case MurojaatStatus.jarayonda:
        return StatusMeta(_amber, t.mStatusJarayonda, Icons.autorenew);
      case MurojaatStatus.bajarildiKutilmoqda:
        return StatusMeta(_green, t.mStatusKutilmoqda, Icons.verified_outlined);
      case MurojaatStatus.bajarildi:
        return StatusMeta(_green, t.mStatusBajarildi, Icons.check_circle);
      case MurojaatStatus.bajarilmadi:
        return StatusMeta(_red, t.mStatusBajarilmadi, Icons.report_gmailerrorred);
    }
  }
}
