import 'package:app_volei/core/models/models.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class StatusTag extends StatelessWidget {
  final AttendeeStatus? status;
  final String? customText;
  const StatusTag({super.key, this.status, this.customText});

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String statusText;
    IconData? iconData; // <-- Icone agora é opcional

    if (customText != null) {
      backgroundColor = corEnquete.withOpacity(0.1);
      textColor = corEnquete;
      statusText = customText!;
      iconData = Icons.poll; // <-- Ícone para Votação
    } else {
      switch (status) {
        case AttendeeStatus.confirmed:
          backgroundColor = corConfirmado.withOpacity(0.1);
          textColor = corConfirmado;
          iconData = Icons.check_circle;
          statusText = 'Confirmado';
          break;
        case AttendeeStatus.declined:
          backgroundColor = corRecusado.withOpacity(0.1);
          textColor = corRecusado;
          iconData = Icons.cancel;
          statusText = 'Recusado';
          break;
        default:
          backgroundColor = corPendente.withOpacity(0.1);
          textColor = corPendente;
          iconData = Icons.watch_later;
          statusText = 'Pendente';
          break;
      }
    }

    return Container(
      width: 120.0, // <--- A MÁGICA ACONTECE AQUI: LARGURA FIXA
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: backgroundColor, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center, // <-- Centraliza o conteúdo
        mainAxisSize: MainAxisSize.min,
        children: [
          ...[ // <-- Mostra o ícone se ele existir
          Icon(iconData, color: textColor, size: 16),
          const SizedBox(width: 4),
        ],
          Text(statusText,
              style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
        ],
      ),
    );
  }
}