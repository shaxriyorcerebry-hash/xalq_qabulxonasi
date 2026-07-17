import 'package:flutter/material.dart';

import '../core/l10n.dart';

/// Info-home kartasi.
class InfoCard {
  final String route; // ichki navigatsiya kaliti
  final IconData icon;
  final Map<Lang, String> title;
  final Map<Lang, String> desc;
  const InfoCard({
    required this.route,
    required this.icon,
    required this.title,
    required this.desc,
  });
}

/// Navbat yo'nalishi (bo'lim).
class Direction {
  final String code; // talon prefiksi, masalan "A"
  final IconData icon;
  final Map<Lang, String> name;
  final Map<Lang, String> responsible;
  final String room;
  final int waitingCount; // oldinda kutayotganlar
  const Direction({
    required this.code,
    required this.icon,
    required this.name,
    required this.responsible,
    required this.room,
    required this.waitingCount,
  });
}

/// Berilgan talon.
class Ticket {
  final String number; // "A-045"
  final Map<Lang, String> directionName;
  final Map<Lang, String> responsible;
  final String room;
  final int peopleAhead;
  final String estimatedTime; // "12:47"
  final TicketStatus status;

  const Ticket({
    required this.number,
    required this.directionName,
    required this.responsible,
    required this.room,
    required this.peopleAhead,
    required this.estimatedTime,
    this.status = TicketStatus.waiting,
  });

  Ticket copyWith({int? peopleAhead, TicketStatus? status}) => Ticket(
        number: number,
        directionName: directionName,
        responsible: responsible,
        room: room,
        peopleAhead: peopleAhead ?? this.peopleAhead,
        estimatedTime: estimatedTime,
        status: status ?? this.status,
      );
}

enum TicketStatus { waiting, serving, calling, done }

/// Boshqa navbatlar (holati tablosidagi ro'yxat).
class QueueEntry {
  final String number;
  final int peopleAhead;
  final String room;
  final TicketStatus status;
  const QueueEntry({
    required this.number,
    required this.peopleAhead,
    required this.room,
    required this.status,
  });
}

/// AI suhbat xabari.
class ChatMsg {
  final bool fromUser;
  final String text;
  const ChatMsg({required this.fromUser, required this.text});
}
