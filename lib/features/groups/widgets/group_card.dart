import 'package:app_volei/app/routing/app_routes.dart'; // Atualizado
import 'package:app_volei/core/models/models.dart'; // Atualizado
import 'package:flutter/material.dart';


class GroupCard extends StatelessWidget {
  final String groupId;
  final String groupName;
  final int memberCount;
  final int eventCount;
  final Color borderColor;
  final Color tagColor;
  final String tagText;
  final Color? buttonColor;
  final List<EventInfo> events;

  const GroupCard({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.memberCount,
    required this.eventCount,
    required this.borderColor,
    required this.tagColor,
    required this.tagText,
    required this.events,
    this.buttonColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.groupDetail,
          arguments: {
            'groupId': groupId,
            'groupName': groupName,
          },
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.0),
          border: Border(left: BorderSide(color: borderColor, width: 6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded( // <-- ADICIONADO
                    child: Text(
                      groupName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                      maxLines: 1, // <-- ADICIONADO
                      overflow: TextOverflow.ellipsis, // <-- ADICIONADO
                    ),
                  ),
                  // const Spacer(), // <-- REMOVIDO
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: tagColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(tagText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  /*SizedBox(
                    width: 72,
                    height: 24,
                    child: Stack(
                      children: const [
                        Positioned(
                            left: 0,
                            child: CircleAvatar(
                                radius: 12,
                                backgroundImage: NetworkImage(
                                    'https://i.pravatar.cc/30?img=1'))),
                        Positioned(
                            left: 16,
                            child: CircleAvatar(
                                radius: 12,
                                backgroundImage: NetworkImage(
                                    'https://i.pravatar.cc/30?img=2'))),
                        Positioned(
                            left: 32,
                            child: CircleAvatar(
                                radius: 12,
                                backgroundImage: NetworkImage(
                                    'https://i.pravatar.cc/30?img=3'))),
                        Positioned(
                            left: 48,
                            child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.grey,
                                child: Text('+9',
                                    style: TextStyle(
                                        fontSize: 8, color: Colors.white)))),
                      ],
                    ),
                  ),*/
                  const SizedBox(width: 8),
                  Text('$memberCount pessoas',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(width: 16),
                  const Icon(Icons.calendar_today,
                      color: Colors.grey, size: 14),
                  const SizedBox(width: 4),
                  Text('$eventCount eventos',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const Divider(height: 24),
              Column(
                children: [
                  for (int i = 0; i < events.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                          bottom: i < events.length - 1 ? 6.0 : 0),
                      child: EventRow(info: events[i]),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.groupDetail,
                      arguments: {
                        'groupId': groupId,
                        'groupName': groupName,
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor ?? const Color(0xFF34495E),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Ver Grupo',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EventRow extends StatelessWidget {
  final EventInfo info;
  const EventRow({required this.info, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEBFFEE).withOpacity(0.2),
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: const Color(0xFFEBEBEB)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        child: Row(
          children: [
            const Icon(Icons.watch_later_outlined,
                color: Colors.grey, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                info.title,
                style: const TextStyle(fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(info.icon, color: info.iconColor, size: 20),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 14),
          ],
        ),
      ),
    );
  }
}