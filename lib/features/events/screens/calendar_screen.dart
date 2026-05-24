import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:app_volei/app/theme/app_colors.dart';
import 'package:app_volei/features/events/widgets/status_tag.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final EventService _eventService = EventService();
  final GroupService _groupService = GroupService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  late final ValueNotifier<List<dynamic>> _selectedDayItems;
  Map<DateTime, List<Event>> _allEvents = {};
  Map<DateTime, List<Map<String, dynamic>>> _allPolls = {};
  Map<String, AttendeeStatus> _eventStatuses = {};

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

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

  AttendeeStatus _getEventStatus(Map<String, dynamic> eventData) {
    if (_currentUserId == null) return AttendeeStatus.pending;

    final confirmedUids = List<String>.from(eventData['confirmedUids'] ?? []);
    if (confirmedUids.contains(_currentUserId)) {
      return AttendeeStatus.confirmed;
    }

    final declinedUids = List<String>.from(eventData['declinedUids'] ?? []);
    if (declinedUids.contains(_currentUserId)) {
      return AttendeeStatus.declined;
    }

    return AttendeeStatus.pending;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('calendarScreen'),
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Meu Calendário',
            style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _eventService.getAllEventsForUserStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar eventos.'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          _allEvents = {};
          _allPolls = {};
          _eventStatuses = {};
          for (var doc in snapshot.data!.docs) {
            final eventData = doc.data() as Map<String, dynamic>;

            final bool isPoll = eventData['isPoll'] ?? false;

            if (isPoll) {
              final deadlineTimestamp =
                  eventData['votingDeadline'] as Timestamp?;
              if (deadlineTimestamp != null) {
                final deadlineDate = deadlineTimestamp.toDate();
                final normalizedDay = DateTime.utc(
                    deadlineDate.year, deadlineDate.month, deadlineDate.day);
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
              final eventTimestamp = eventData['eventDate'] as Timestamp?;
              final eventDate = eventTimestamp?.toDate();
              if (eventDate != null) {
                final normalizedDay = DateTime.utc(
                    eventDate.year, eventDate.month, eventDate.day);

                final event = Event(
                  id: doc.id,
                  title: eventData['name'] ?? '',
                  location: eventData['location'] ?? 'Local não definido',
                  date: eventDate,
                  attendees: (eventData['confirmedUids'] as List?)?.length ?? 0,
                  groupId: eventData['groupId'] ?? '',
                );

                _eventStatuses[event.id] = _getEventStatus(eventData);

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

          // Correção para Overflow em modo paisagem
          return SingleChildScrollView(
            child: Column(
              children: [
                _buildCalendarCard(),
                const SizedBox(height: 8.0),
                ValueListenableBuilder<List<dynamic>>(
                  valueListenable: _selectedDayItems,
                  builder: (context, value, _) {
                    if (value.isEmpty) {
                      return const Center(
                          child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text('Nenhum evento para o dia selecionado.'),
                      ));
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: value.length,
                      itemBuilder: (context, index) {
                        final item = value[index];
                        if (item is Event) {
                          final status =
                              _eventStatuses[item.id] ?? AttendeeStatus.pending;
                          return _EventCalendarCard(
                              event: item,
                              status: status,
                              groupService: _groupService);
                        } else if (item is Map) {
                          return _PollCalendarCard(
                              pollData: item as Map<String, dynamic>,
                              groupService: _groupService);
                        }
                        return const SizedBox.shrink();
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarCard() {
    return Card(
      margin: const EdgeInsets.all(16.0),
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: TableCalendar<dynamic>(
          availableGestures: AvailableGestures.horizontalSwipe,
          locale: 'pt_BR',
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selectedDay, focusedDay) {
            if (!isSameDay(_selectedDay, selectedDay)) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              _selectedDayItems.value = _getItemsForDay(selectedDay);
            }
          },
          calendarFormat: _calendarFormat,
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() {
                _calendarFormat = format;
              });
            }
          },
          eventLoader: _getItemsForDay,
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, date, items) {
              if (items.isEmpty) return null;

              return Positioned(
                bottom: 1,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: items.take(4).map((item) {
                    Color markerColor;
                    if (item is Event) {
                      final status =
                          _eventStatuses[item.id] ?? AttendeeStatus.pending;
                      switch (status) {
                        case AttendeeStatus.confirmed:
                          markerColor = corConfirmado;
                          break;
                        case AttendeeStatus.declined:
                          markerColor = corRecusado;
                          break;
                        default:
                          markerColor = corPendente;
                      }
                    } else {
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
          ),
          headerStyle: const HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_outlined, size: 60, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Sem Eventos no Calendário',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Quando você for convidado para um evento, ele aparecerá aqui.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Card para eventos com data fixa
class _EventCalendarCard extends StatelessWidget {
  final Event event;
  final AttendeeStatus status;
  final GroupService groupService;
  const _EventCalendarCard(
      {required this.event,
      required this.status,
      required this.groupService});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        title: Text(event.title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    color: Colors.grey[600], size: 14),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    event.location,
                    style: TextStyle(color: Colors.grey[600]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(event.date != null
                ? DateFormat("HH:mm", 'pt_BR').format(event.date!)
                : "Horário a definir"),
          ],
        ),
        trailing: StatusTag(status: status),
        onTap: () async {
          if (event.groupId.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Erro: ID do grupo não encontrado.')));
            return;
          }
          final groupSnapshot =
              await groupService.getGroupDetails(event.groupId).first;
          final groupData = groupSnapshot.data() as Map<String, dynamic>?;
          final groupName = groupData?['name'] ?? 'Nome do Grupo';

          if (context.mounted) {
            Navigator.pushNamed(context, AppRoutes.eventDetail, arguments: {
              'eventId': event.id,
              'groupName': groupName
            });
          }
        },
      ),
    );
  }
}

// Card para eventos em votação (enquetes)
class _PollCalendarCard extends StatelessWidget {
  final Map<String, dynamic> pollData;
  final GroupService groupService;
  const _PollCalendarCard(
      {required this.pollData, required this.groupService});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        title: Text(pollData['name'] ?? 'Evento em votação',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('Clique para ver as opções e votar'),
        trailing: const StatusTag(
          status: AttendeeStatus.pending,
          customText: "Votação",
        ),
        onTap: () async {
          final eventId = pollData['id'];
          final eventDoc = await FirebaseFirestore.instance
              .collection('events')
              .doc(eventId)
              .get();
          final groupId = eventDoc.data()?['groupId'];

          if (groupId == null) return;

          final groupSnapshot =
              await groupService.getGroupDetails(groupId).first;
          final groupData = groupSnapshot.data() as Map<String, dynamic>?;
          final groupName = groupData?['name'] ?? 'Nome do Grupo';

          if (context.mounted) {
            Navigator.pushNamed(context, AppRoutes.eventDetail, arguments: {
              'eventId': eventId,
              'groupName': groupName
            });
          }
        },
      ),
    );
  }
}