import 'package:flutter/material.dart';

/// Representa um utilizador da aplicação de forma simplificada.
class AppUser {
  final String uid;
  final String name;

  AppUser({required this.uid, required this.name});
}

/// Representa um evento.
class Event {
  final String id;
  final String title;
  final String location;
  final DateTime? date; // Alterado para opcional
  final int attendees;
  final String groupId;

  Event({
    required this.id,
    required this.title,
    required this.location,
    this.date,
    required this.attendees,
    required this.groupId,
  });
}

/// Representa os possíveis estados de presença de um participante num evento.
enum AttendeeStatus { confirmed, pending, declined }

/// Representa um participante de um evento, combinando os dados do utilizador e o seu estado de presença.
class EventAttendee {
  final AppUser user;
  final AttendeeStatus status;
  final int skillLevel;

  EventAttendee({required this.user, required this.status, required this.skillLevel});
}

// --- NOVAS CLASSES PARA A FUNCIONALIDADE DE ENQUETE ---

/// Representa uma opção de data/hora numa enquete de evento.
class PollOption {
  final DateTime dateTime;
  final List<String> votes; // Lista de UIDs dos utilizadores que votaram

  PollOption({required this.dateTime, required this.votes});
}

/// Uma classe "pacote" para retornar os detalhes de um evento e a sua lista de participantes de uma só vez.
class EventDetailsBundle {
  final Map<String, dynamic> eventData;
  final List<EventAttendee> attendees;
  final dynamic groupDoc;
  final List<PollOption> pollOptions; // CAMPO ADICIONADO

  EventDetailsBundle({
    required this.eventData, 
    required this.attendees, 
    this.groupDoc,
    this.pollOptions = const [], // Valor padrão
  });
}

// --- FIM DAS NOVAS CLASSES ---

/// Representa os possíveis papéis de um membro num grupo.
enum MemberRole { owner, admin, member }

/// Representa um membro de um grupo, combinando os dados do utilizador e o seu papel.
class GroupMember {
  final AppUser user;
  final MemberRole role;
  final int skillLevel;

  GroupMember({required this.user, required this.role, required this.skillLevel});
}


class EventInfo {
  final String title;
  final IconData icon;
  final Color iconColor;

  const EventInfo({
    required this.title,
    required this.icon,
    required this.iconColor,
  });
}