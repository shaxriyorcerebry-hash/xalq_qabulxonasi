import 'package:flutter/material.dart';

import '../core/l10n.dart';

// ── Info-home kartasi ───────────────────────────────────────────────
class InfoCard {
  final String route;
  final IconData icon;
  final Map<Lang, String> title;
  final Map<Lang, String> desc;
  const InfoCard({required this.route, required this.icon, required this.title, required this.desc});
}

// ── Navbat yo'nalishi (GET /kiosk/directions) ───────────────────────
class Direction {
  final int id;
  final String nameUz;
  final String nameRu;
  final String? department;
  final String room; // room_number
  final int sortOrder;

  const Direction({
    required this.id,
    required this.nameUz,
    required this.nameRu,
    this.department,
    required this.room,
    this.sortOrder = 0,
  });

  String name(Lang lang) => lang == Lang.ru ? nameRu : nameUz; // en → uz

  factory Direction.fromJson(Map<String, dynamic> j) => Direction(
        id: j['id'] as int,
        nameUz: (j['name_uz'] ?? '') as String,
        nameRu: (j['name_ru'] ?? j['name_uz'] ?? '') as String,
        department: j['department'] as String?,
        room: '${j['room_number'] ?? ''}',
        sortOrder: (j['sort_order'] ?? 0) as int,
      );
}

// ── Talon holati (queue_entries enum) ───────────────────────────────
enum TicketStatus { issued, called, checkedIn, inService, completed, cancelled, skipped }

TicketStatus ticketStatusFrom(String? s) {
  switch (s) {
    case 'called':
      return TicketStatus.called;
    case 'checked_in':
      return TicketStatus.checkedIn;
    case 'in_service':
      return TicketStatus.inService;
    case 'completed':
      return TicketStatus.completed;
    case 'cancelled':
      return TicketStatus.cancelled;
    case 'skipped':
      return TicketStatus.skipped;
    case 'issued':
    default:
      return TicketStatus.issued;
  }
}

// ── Talon (POST /kiosk/tickets + GET /kiosk/tickets/{qr}) ────────────
class Ticket {
  final String number; // ticket_number
  final String? qrToken;
  final String? qrUrl;
  final String directionName;
  final String room;
  final int position;
  final int? estimatedWaitMinutes;
  final TicketStatus status;

  const Ticket({
    required this.number,
    this.qrToken,
    this.qrUrl,
    required this.directionName,
    required this.room,
    required this.position,
    this.estimatedWaitMinutes,
    this.status = TicketStatus.issued,
  });

  Ticket copyWith({int? position, TicketStatus? status, String? room, String? directionName}) => Ticket(
        number: number,
        qrToken: qrToken,
        qrUrl: qrUrl,
        directionName: directionName ?? this.directionName,
        room: room ?? this.room,
        position: position ?? this.position,
        estimatedWaitMinutes: estimatedWaitMinutes,
        status: status ?? this.status,
      );

  /// POST /kiosk/tickets javobi (yo'nalish nomini alohida beramiz).
  factory Ticket.fromCreate(Map<String, dynamic> j, {required String directionName}) => Ticket(
        number: '${j['ticket_number'] ?? '—'}',
        qrToken: j['qr_token'] as String?,
        qrUrl: j['qr_url'] as String?,
        directionName: directionName,
        room: '${j['room_number'] ?? ''}',
        position: (j['position'] ?? 0) as int,
        estimatedWaitMinutes: j['estimated_wait_minutes'] as int?,
        status: ticketStatusFrom(j['status'] as String?),
      );

  /// GET /kiosk/tickets/{qr_token} javobi — mavjud qr_token/qr_url saqlanadi.
  Ticket withStatus(Map<String, dynamic> j) => Ticket(
        number: '${j['ticket_number'] ?? number}',
        qrToken: qrToken,
        qrUrl: qrUrl,
        directionName: '${j['direction_name'] ?? directionName}',
        room: '${j['room_number'] ?? room}',
        position: (j['position'] ?? position) as int,
        estimatedWaitMinutes: estimatedWaitMinutes,
        status: ticketStatusFrom(j['status'] as String?),
      );
}

/// Navbat holati tablosidagi boshqa navbatlar (demo).
class QueueEntry {
  final String number;
  final int position;
  final String room;
  final TicketStatus status;
  const QueueEntry({required this.number, required this.position, required this.room, required this.status});
}

// ── AI (POST /avatar/ask) ───────────────────────────────────────────
class Citation {
  final String title;
  final String url;
  final String snippet;
  const Citation({required this.title, required this.url, required this.snippet});

  factory Citation.fromJson(Map<String, dynamic> j) => Citation(
        title: '${j['title'] ?? ''}',
        url: '${j['url'] ?? ''}',
        snippet: '${j['snippet'] ?? ''}',
      );
}

class AiRouting {
  final bool shouldRoute;
  final int? directionId;
  final String? directionName;
  final String? reason;
  const AiRouting({this.shouldRoute = false, this.directionId, this.directionName, this.reason});

  factory AiRouting.fromJson(Map<String, dynamic>? j) => AiRouting(
        shouldRoute: (j?['should_route'] ?? false) as bool,
        directionId: j?['direction_id'] as int?,
        directionName: j?['direction_name'] as String?,
        reason: j?['reason'] as String?,
      );
}

class AiAnswer {
  final String? sessionId;
  final String answer;
  final List<Citation> citations;
  final AiRouting routing;
  final bool grounded;
  final String? disclaimer;

  const AiAnswer({
    this.sessionId,
    required this.answer,
    this.citations = const [],
    this.routing = const AiRouting(),
    this.grounded = false,
    this.disclaimer,
  });

  factory AiAnswer.fromJson(Map<String, dynamic> j) => AiAnswer(
        sessionId: j['session_id'] as String?,
        answer: '${j['answer'] ?? ''}',
        citations: ((j['citations'] as List?) ?? [])
            .map((e) => Citation.fromJson(e as Map<String, dynamic>))
            .toList(),
        routing: AiRouting.fromJson(j['routing'] as Map<String, dynamic>?),
        grounded: (j['grounded'] ?? false) as bool,
        disclaimer: j['disclaimer'] as String?,
      );
}

/// AI suhbat xabari. AI xabarida to'liq `answer` (citations/routing) bo'lishi mumkin.
class ChatMsg {
  final bool fromUser;
  final String text;
  final AiAnswer? answer;
  const ChatMsg({required this.fromUser, required this.text, this.answer});
}

// ── Murojaat (ADR-011 — hali API yo'q, mock) ────────────────────────
enum MurojaatStatus { yangi, jarayonda, bajarildiKutilmoqda, bajarildi, bajarilmadi }

class Murojaat {
  final String id;
  final Map<Lang, String> title;
  final Map<Lang, String> body;
  final String directionName;
  final DateTime createdAt;
  final MurojaatStatus status;
  final Map<Lang, String>? isbot; // mas'ul isboti (bajarildi_kutilmoqda holatida)
  final DateTime? deadline;

  const Murojaat({
    required this.id,
    required this.title,
    required this.body,
    required this.directionName,
    required this.createdAt,
    required this.status,
    this.isbot,
    this.deadline,
  });

  Murojaat copyWith({MurojaatStatus? status}) => Murojaat(
        id: id,
        title: title,
        body: body,
        directionName: directionName,
        createdAt: createdAt,
        status: status ?? this.status,
        isbot: isbot,
        deadline: deadline,
      );
}
