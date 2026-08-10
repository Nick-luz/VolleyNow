import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/app/theme/app_colors.dart';

// Imports dos novos widgets que quebramos
import 'package:app_volei/features/events/widgets/detail/event_header.dart';
import 'package:app_volei/features/events/widgets/detail/event_config_card.dart';
import 'package:app_volei/features/events/widgets/detail/event_action_buttons.dart';
import 'package:app_volei/features/events/widgets/detail/attendee_list.dart';
import 'package:app_volei/features/events/widgets/detail/poll_section.dart';
import 'package:app_volei/features/events/widgets/detail/invite_more_sheet.dart';
import 'package:app_volei/features/events/widgets/detail/edit_event_sheet.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;
  final String groupName;

  const EventDetailScreen({
    super.key,
    required this.eventId,
    required this.groupName,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final EventService _eventService = EventService();
  final GroupService _groupService = GroupService();
  late Future<EventDetailsBundle> _eventDetailsFuture;

  @override
  void initState() {
    super.initState();
    _loadEventDetails();
  }

  void _loadEventDetails() {
    _eventDetailsFuture =
        _eventService.getEventDetailsWithAttendees(widget.eventId);
  }

  Future<void> _updateAttendance(AttendeeStatus status) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(status == AttendeeStatus.confirmed
            ? 'Presença confirmada!'
            : 'Presença recusada.'),
        backgroundColor:
            status == AttendeeStatus.confirmed ? corConfirmado : corRecusado,
      ),
    );
    await _eventService.updateAttendanceStatus(widget.eventId, status);
    setState(() {
      _loadEventDetails();
    });
  }

  Future<void> _castVote(DateTime optionDateTime, bool vote) async {
    try {
      await _eventService.castVoteOnPoll(widget.eventId, optionDateTime, vote);
      setState(() {
        _loadEventDetails();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao votar: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _finalizePollNow() async {
    try {
      await _eventService.finalizePoll(widget.eventId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enquete finalizada e data do evento definida!'),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() {
        _loadEventDetails();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Erro ao finalizar enquete: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteEvent() async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Excluir Evento',
        content:
            'Tem a certeza de que deseja excluir este evento permanentemente?',
        confirmText: 'Excluir');

    if (confirm && mounted) {
      try {
        await _eventService.deleteEvent(widget.eventId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Evento excluído com sucesso.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(); // Volta para o ecrã anterior
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao excluir evento: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<bool> _showConfirmationDialog(
      {required String title,
      required String content,
      required String confirmText}) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child:
                    Text(confirmText, style: const TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showInviteMoreSheet(
      Map<String, dynamic> eventData, DocumentSnapshot? groupDoc) {
    final String groupId = eventData['groupId'] ?? '';
    final List<String> currentInvitedIds =
        List<String>.from(eventData['invitedUids'] ?? []);

    if (groupId.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("ID do grupo não encontrado.")));
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return InviteMoreSheet(
          groupId: groupId,
          eventId: widget.eventId,
          currentInvitedIds: currentInvitedIds,
          groupService: _groupService,
          eventService: _eventService,
        );
      },
    ).then((invited) {
      if (invited == true) {
        setState(() {
          _loadEventDetails();
        });
      }
    });
  }

  void _showEditEventSheet(
      Map<String, dynamic> eventData, String? currentUserId) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return EditEventSheet(
          eventId: widget.eventId,
          initialData: eventData,
          eventService: _eventService,
          currentUserId: currentUserId,
        );
      },
    ).then((updated) {
      if (updated == true) {
        setState(() {
          _loadEventDetails();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: FutureBuilder<EventDetailsBundle>(
        future: _eventDetailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Erro ao carregar o evento: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('Evento não encontrado.'));
          }

          final bundle = snapshot.data!;
          final eventData = bundle.eventData;
          final attendees = bundle.attendees;
          final groupDoc = bundle.groupDoc;

          final groupData = groupDoc?.data() as Map<String, dynamic>? ?? {};
          final ownerId = groupData['ownerId'];
          final adminIds = List<String>.from(groupData['admins'] ?? []);
          final canManageEvent = (currentUserId != null &&
              (currentUserId == ownerId || adminIds.contains(currentUserId)));

          final invitedUids =
              List<String>.from(eventData['invitedUids'] ?? []);
          final bool isInvited =
              currentUserId != null && invitedUids.contains(currentUserId);

          final bool isPoll = eventData['isPoll'] == true;

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Text('Detalhes do Evento',
                  style: TextStyle(color: Colors.black)),
              actions: [
                if (canManageEvent)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: _deleteEvent,
                    tooltip: 'Excluir Evento',
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Image.asset('assets/icons/volleyball_filled.png',
                      width: 38),
                ),
              ],
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
            body: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                EventHeader(
                    eventData: eventData,
                    groupName: widget.groupName,
                    attendees: attendees),
                const SizedBox(height: 16),
                if (isPoll && isInvited)
                  PollSection(
                    pollOptions: bundle.pollOptions,
                    attendees: attendees,
                    onVote: _castVote,
                    currentUserId: currentUserId,
                    canManageEvent: canManageEvent,
                    onFinalize: _finalizePollNow,
                  )
                else
                  EventConfigCard(
                    eventData: eventData,
                    canManageEvent: canManageEvent,
                    onEditPressed: () =>
                        _showEditEventSheet(eventData, currentUserId),
                  ),
                const SizedBox(height: 16),
                if (!isPoll && isInvited)
                  EventActionButtons(
                    onSeeTeams: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.teams,
                        arguments: {
                          'eventId': widget.eventId,
                          'groupName': widget.groupName,
                        },
                      );
                    },
                    onAccept: () => _updateAttendance(AttendeeStatus.confirmed),
                    onDecline: () => _updateAttendance(AttendeeStatus.declined),
                  ),
                if (!isPoll) const SizedBox(height: 16),
                AttendeeList(
                  attendees: attendees,
                  canManageEvent: canManageEvent,
                  onInviteMorePressed: () =>
                      _showInviteMoreSheet(eventData, groupDoc),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}