import 'package:app_volei/core/models/models.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class PollSection extends StatelessWidget {
  final List<PollOption> pollOptions;
  final List<EventAttendee> attendees;
  final Function(DateTime, bool) onVote;
  final String? currentUserId;
  final bool canManageEvent;
  final VoidCallback onFinalize;

  const PollSection({
    super.key,
    required this.pollOptions,
    required this.attendees,
    required this.onVote,
    this.currentUserId,
    required this.canManageEvent,
    required this.onFinalize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vote na melhor data para o evento',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (pollOptions.isEmpty)
            const Text('Nenhuma opção de data foi adicionada.')
          else
            ...pollOptions.map((option) {
              final hasVoted =
                  currentUserId != null && option.votes.contains(currentUserId);
              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                    DateFormat("EEEE, d 'de' MMMM 'às' HH:mm", 'pt_BR')
                        .format(option.dateTime)),
                subtitle: Text('${option.votes.length} votos'),
                value: hasVoted,
                onChanged: (bool? value) {
                  if (value != null) {
                    onVote(option.dateTime, value);
                  }
                },
              );
            }).toList(),
          if (canManageEvent) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Finalizar Enquete Agora'),
                onPressed: onFinalize,
                style: ElevatedButton.styleFrom(
                  backgroundColor: corConfirmado,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ]
        ],
      ),
    );
  }
}