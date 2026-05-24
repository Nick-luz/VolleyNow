import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class EventHeader extends StatelessWidget {
  final Map<String, dynamic> eventData;
  final String groupName;
  final List<EventAttendee> attendees;

  const EventHeader(
      {super.key,
      required this.eventData,
      required this.groupName,
      required this.attendees});

  @override
  Widget build(BuildContext context) {
    final confirmed =
        attendees.where((a) => a.status == AttendeeStatus.confirmed).length;
    final declined =
        attendees.where((a) => a.status == AttendeeStatus.declined).length;
    final pending =
        attendees.where((a) => a.status == AttendeeStatus.pending).length;

    String formattedDate = 'Data a definir';
    if (eventData['eventDate'] != null) {
      final DateTime eventDateTime =
          (eventData['eventDate'] as Timestamp).toDate();
      formattedDate =
          DateFormat("EEEE, d 'de' MMMM 'às' HH:mm", 'pt_BR').format(eventDateTime);
    }

    final String location = eventData['location'] ?? 'Local não definido';

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(eventData['name'] ?? 'Nome do Evento',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('Por: $groupName',
                    style: const TextStyle(color: Colors.grey, fontSize: 14)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  color: corPrincipal, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location,
                  style: const TextStyle(
                    color: corPrincipal,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today, color: corPrincipal, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    color: corPrincipal,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              StatCounter(
                  count: attendees.length.toString(),
                  label: 'Convidados',
                  color: corPrincipal),
              StatCounter(
                  count: confirmed.toString(),
                  label: 'Confirmados',
                  color: corConfirmado),
              StatCounter(
                  count: pending.toString(),
                  label: 'Pendente',
                  color: corPendente),
              StatCounter(
                  count: declined.toString(),
                  label: 'Recusados',
                  color: corRecusado),
            ],
          ),
        ],
      ),
    );
  }
}

class StatCounter extends StatelessWidget {
  final String count;
  final String label;
  final Color color;

  const StatCounter(
      {super.key,
      required this.count,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(count,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}