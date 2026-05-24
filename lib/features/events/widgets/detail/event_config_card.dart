import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventConfigCard extends StatelessWidget {
  final Map<String, dynamic> eventData;
  final bool canManageEvent;
  final VoidCallback onEditPressed;

  const EventConfigCard(
      {super.key,
      required this.eventData,
      required this.canManageEvent,
      required this.onEditPressed});

  @override
  Widget build(BuildContext context) {
    final deadlineTimestamp = (eventData['isPoll'] == true
        ? eventData['votingDeadline']
        : eventData['confirmationDeadline']) as Timestamp?;
    String deadlineText = 'Não definida';
    if (deadlineTimestamp != null) {
      final deadlineDateTime = deadlineTimestamp.toDate();
      deadlineText =
          DateFormat("d 'de' MMMM 'às' HH:mm", 'pt_BR').format(deadlineDateTime);
    }
    final String deadlineLabel = eventData['isPoll'] == true
        ? 'Data Limite para Votação'
        : 'Data Limite para Confirmação';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Configuração da Partida',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              if (canManageEvent)
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.grey[700]),
                  onPressed: onEditPressed,
                )
            ],
          ),
          const SizedBox(height: 8),
          Text(
              'Jogadores por time: ${eventData['playersPerTeam'] ?? 'Automático'}'),
          Text(
              'Método de Sorteio: ${eventData['drawMethod'] ?? 'Não definido'}'),
          Text('$deadlineLabel: $deadlineText'),
        ],
      ),
    );
  }
}