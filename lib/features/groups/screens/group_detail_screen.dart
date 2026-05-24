import 'package:app_volei/features/events/widgets/create_event_sheet.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  final GroupService _groupService = GroupService();
  final EventService _eventService = EventService();
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  late final ValueNotifier<List<dynamic>> _selectedDayItems;
  Map<DateTime, List<Event>> _allEvents = {};
  Map<DateTime, List<Map<String, dynamic>>> _allPolls = {};

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _selectedDayItems = ValueNotifier(_getItemsForDay(_selectedDay!));
  }

  @override
  void dispose() {
    _selectedDayItems.dispose();
    super.dispose();
  }

  List<dynamic> _getItemsForDay(DateTime day) {
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    final events = _allEvents[normalizedDay] ?? [];
    final polls = _allPolls[normalizedDay] ?? [];
    return [...events, ...polls];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _selectedDayItems.value = _getItemsForDay(selectedDay);
      });
    }
  }

  void _showCreateEventBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return CreateEventSheet(groupId: widget.groupId);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
        stream: _groupService.getGroupDetails(widget.groupId),
        builder: (context, groupSnapshot) {
          bool canCreateEvent = false;
          if (groupSnapshot.hasData) {
            final groupData =
                groupSnapshot.data?.data() as Map<String, dynamic>? ?? {};
            final ownerId = groupData['ownerId'];
            final adminIds = List<String>.from(groupData['admins'] ?? []);
            final currentUserId = FirebaseAuth.instance.currentUser?.uid;

            canCreateEvent = (currentUserId != null &&
                (currentUserId == ownerId || adminIds.contains(currentUserId)));
          }

          return Scaffold(
            backgroundColor: Colors.grey[100],
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                widget.groupName,
                style: const TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Image.asset(
                    'assets/icons/volleyball_filled.png',
                    width: 38,
                  ),
                ),
              ],
            ),
            body: StreamBuilder<QuerySnapshot>(
              stream: _eventService.getAllEventsForGroup(widget.groupId),
              builder: (context, eventSnapshot) {
                if (eventSnapshot.hasData) {
                  _allEvents = {};
                  _allPolls = {};
                  for (var doc in eventSnapshot.data!.docs) {
                    final eventData = doc.data() as Map<String, dynamic>;
                    final bool isPoll = eventData['isPoll'] ?? false;

                    if (isPoll) {
                      final deadlineTimestamp =
                          eventData['votingDeadline'] as Timestamp?;
                      if (deadlineTimestamp != null) {
                        final deadlineDate = deadlineTimestamp.toDate();
                        final normalizedDay = DateTime.utc(
                            deadlineDate.year,
                            deadlineDate.month,
                            deadlineDate.day);
                        if (_allPolls[normalizedDay] == null) {
                          _allPolls[normalizedDay] = [];
                        }
                        _allPolls[normalizedDay]!.add({
                          'id': doc.id,
                          'name': eventData['name'],
                          'type': 'poll'
                        });
                      }
                    } else {
                      final eventTimestamp =
                          eventData['eventDate'] as Timestamp?;
                      final eventDate = eventTimestamp?.toDate();
                      if (eventDate != null) {
                        final normalizedDay = DateTime.utc(
                            eventDate.year, eventDate.month, eventDate.day);

                        final event = Event(
                            id: doc.id,
                            title: eventData['name'] ?? '',
                            location:
                                eventData['location'] ?? 'Local não definido',
                            date: eventDate,
                            attendees: (eventData['confirmedUids'] as List?)
                                    ?.length ??
                                0,
                            groupId: eventData['groupId'] ?? '');

                        if (_allEvents[normalizedDay] == null) {
                          _allEvents[normalizedDay] = [];
                        }
                        _allEvents[normalizedDay]!.add(event);
                      }
                    }
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _selectedDayItems.value = _getItemsForDay(_selectedDay!);
                    }
                  });
                }

                return SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildGroupInfoCard(groupSnapshot.data),
                      const SizedBox(height: 16),
                      _buildCalendarCard(),
                      const SizedBox(height: 16),
                      _buildUpcomingEventsSection(),
                    ],
                  ),
                );
              },
            ),
            floatingActionButton: canCreateEvent
                ? FloatingActionButton(
                    shape: const CircleBorder(),
                    onPressed: _showCreateEventBottomSheet,
                    backgroundColor: corPrincipal,
                    child: const Icon(Icons.add, color: Colors.white),
                  )
                : null,
          );
        });
  }

  Widget _buildGroupInfoCard(DocumentSnapshot? groupSnapshot) {
    final groupData =
        groupSnapshot?.data() as Map<String, dynamic>? ?? {};
    final memberCount = (groupData['members'] as List?)?.length ?? 0;
    final description = groupData['description'] ?? 'Sem descrição.';
    final groupName = groupData['name'] ?? widget.groupName;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEBEBEB),
          width: 2.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  groupName,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () {
                  _groupService.shareGroupInvite(widget.groupId, groupName);
                },
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Compartilhar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: corPrincipal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.groupMembers,
                      arguments: widget.groupId);
                },
                child:
                    _InfoStat(count: memberCount.toString(), label: 'Membros'),
              ),
              const SizedBox(width: 32),
              _InfoStat(
                  count: (_allEvents.values.expand((e) => e).length +
                          _allPolls.values.expand((e) => e).length)
                      .toString(),
                  label: 'Eventos'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12.0)),
      padding: const EdgeInsets.all(16.0),
      child: TableCalendar<dynamic>(
        locale: 'pt_BR',
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: _onDaySelected,
        eventLoader: _getItemsForDay,
        availableGestures: AvailableGestures.none,
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, date, items) {
            if (items.isEmpty) return null;
            return Positioned(
              bottom: 1,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: items.take(4).map((item) {
                  Color markerColor = corSecundaria;
                  if (item is Map && item['type'] == 'poll') {
                    markerColor = corEnquete;
                  }
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: markerColor,
                      shape: BoxShape.circle,
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
        calendarStyle: const CalendarStyle(
          selectedDecoration: BoxDecoration(
            color: corPrincipal,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: corSecundaria,
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: corSecundaria,
            shape: BoxShape.circle,
          ),
        ),
        headerStyle: const HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
        ),
      ),
    );
  }

  Widget _buildUpcomingEventsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Itens para o Dia Selecionado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ValueListenableBuilder<List<dynamic>>(
            valueListenable: _selectedDayItems,
            builder: (context, value, _) {
              if (value.isEmpty) {
                return const Center(child: Text('Nenhum item neste dia.'));
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: value.length,
                itemBuilder: (context, index) {
                  final item = value[index];
                  if (item is Event) {
                    return _EventCard(
                      event: item,
                      groupName: widget.groupName,
                    );
                  } else if (item is Map) {
                    return _PollDeadlineCard(
                      pollData: item,
                      groupName: widget.groupName,
                    );
                  }
                  return const SizedBox.shrink();
                },
              );
            },
          )
        ],
      ),
    );
  }
}

class _InfoStat extends StatelessWidget {
  final String count;
  final String label;
  const _InfoStat({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(count,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  final Event event;
  final String groupName;

  const _EventCard({
    required this.event,
    required this.groupName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEBEBEB),
          width: 2.0,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        event.date != null
                            ? DateFormat("EEEE, d 'de' MMMM - HH:mm", 'pt_BR')
                                .format(event.date!)
                            : "Data a definir",
                        style: const TextStyle(
                            color: corSecundaria,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(event.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16.0,
                      runSpacing: 8.0,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on,
                                color: Colors.grey, size: 16),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(event.location,
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 14)),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.people_alt,
                                color: Colors.grey, size: 16),
                            const SizedBox(width: 4),
                            Text('${event.attendees} confirmados',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.eventDetail,
                        arguments: {
                          'eventId': event.id,
                          'groupName': groupName,
                        });
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey[400]!),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Detalhes',
                      style: TextStyle(color: corPrincipal)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.teams, arguments: {
                      'eventId': event.id,
                      'groupName': groupName,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Ver Times'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PollDeadlineCard extends StatelessWidget {
  final Map pollData;
  final String groupName;
  const _PollDeadlineCard({required this.pollData, required this.groupName});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      child: ListTile(
        leading: const Icon(Icons.poll, color: corEnquete),
        title: Text("Fim da votação para: ${pollData['name']}"),
        subtitle: const Text("Clique para votar"),
        onTap: () {
          Navigator.pushNamed(context, AppRoutes.eventDetail, arguments: {
            'eventId': pollData['id'],
            'groupName': groupName,
          });
        },
      ),
    );
  }
}