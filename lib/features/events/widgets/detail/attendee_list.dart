import 'package:app_volei/core/models/models.dart';
import 'package:app_volei/features/events/widgets/status_tag.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class AttendeeList extends StatelessWidget {
  final List<EventAttendee> attendees;
  final bool canManageEvent;
  final VoidCallback onInviteMorePressed;

  const AttendeeList(
      {super.key,
      required this.attendees,
      required this.canManageEvent,
      required this.onInviteMorePressed});

  @override
  Widget build(BuildContext context) {
    attendees.sort((a, b) {
      if (a.status == AttendeeStatus.confirmed &&
          b.status != AttendeeStatus.confirmed) return -1;
      if (a.status != AttendeeStatus.confirmed &&
          b.status == AttendeeStatus.confirmed) return 1;
      if (a.status == AttendeeStatus.pending &&
          b.status == AttendeeStatus.declined) return -1;
      if (a.status == AttendeeStatus.declined &&
          b.status == AttendeeStatus.pending) return 1;
      return a.user.name.compareTo(b.user.name);
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Lista de Convidados',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (canManageEvent)
                IconButton(
                  icon:
                      const Icon(Icons.person_add_alt_1, color: corPrincipal),
                  onPressed: onInviteMorePressed,
                )
            ],
          ),
          const SizedBox(height: 8),
          ...attendees
              .map((attendee) => AttendeeListTile(attendee: attendee))
              .toList()
        ],
      ),
    );
  }
}

class AttendeeListTile extends StatelessWidget {
  final EventAttendee attendee;
  const AttendeeListTile({super.key, required this.attendee});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: corPrincipal.withOpacity(0.1),
            child: Text(
              attendee.user.name.isNotEmpty
                  ? attendee.user.name.substring(0, 1)
                  : '?',
              style: const TextStyle(
                  color: corPrincipal, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(attendee.user.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  'Nível: ${attendee.skillLevel}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          StatusTag(status: attendee.status),
        ],
      ),
    );
  }
}