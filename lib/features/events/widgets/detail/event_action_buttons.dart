import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class EventActionButtons extends StatelessWidget {
  final VoidCallback onSeeTeams;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const EventActionButtons(
      {super.key,
      required this.onSeeTeams,
      required this.onAccept,
      required this.onDecline});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: onSeeTeams,
            style: ElevatedButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Ver Times',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.normal)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
            child: ElevatedButton(
                onPressed: onAccept,
                style: ElevatedButton.styleFrom(
                    backgroundColor: corConfirmado,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Aceitar'))),
        const SizedBox(width: 8),
        Expanded(
            child: ElevatedButton(
                onPressed: onDecline,
                style: ElevatedButton.styleFrom(
                    backgroundColor: corRecusado,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Recusar'))),
      ],
    );
  }
}