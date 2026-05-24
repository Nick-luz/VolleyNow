import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/features/events/widgets/status_tag.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class AllEventsScreen extends StatefulWidget {
  const AllEventsScreen({super.key});

  @override
  State<AllEventsScreen> createState() => _AllEventsScreenState();
}

class _AllEventsScreenState extends State<AllEventsScreen> {
  final EventService _eventService = EventService();
  final GroupService _groupService = GroupService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final Map<String, String> _groupNamesCache = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<String> _getGroupName(String groupId) async {
    if (_groupNamesCache.containsKey(groupId)) {
      return _groupNamesCache[groupId]!;
    }
    try {
      final groupDoc = await _groupService.getGroupDetails(groupId).first;
      final groupName =
          (groupDoc.data() as Map<String, dynamic>)['name'] ?? 'Grupo desconhecido';
      _groupNamesCache[groupId] = groupName;
      return groupName;
    } catch (e) {
      return 'Grupo desconhecido';
    }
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
      key: const ValueKey('allEventsScreen'),
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Pesquisar Eventos...',
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            filled: true,
            fillColor: const Color(0xFFF0F2F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30.0),
              borderSide: BorderSide.none,
            ),
            contentPadding: EdgeInsets.zero,
          ),
        ),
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
            return const Center(
                child: Text('Você não foi convidado para nenhum evento.'));
          }

          var allDocs = snapshot.data!.docs;

          if (_searchQuery.isNotEmpty) {
            allDocs = allDocs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final eventName = data['name']?.toString().toLowerCase() ?? '';
              return eventName.contains(_searchQuery.toLowerCase());
            }).toList();
          }

          allDocs.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;
            final isPollA = dataA['isPoll'] ?? false;
            final isPollB = dataB['isPoll'] ?? false;
            final timestampA = (isPollA
                ? dataA['votingDeadline']
                : dataA['eventDate']) as Timestamp?;
            final timestampB = (isPollB
                ? dataB['votingDeadline']
                : dataB['eventDate']) as Timestamp?;
            if (timestampA == null && timestampB == null) return 0;
            if (timestampA == null) return 1;
            if (timestampB == null) return -1;
            final dateA = timestampA.toDate();
            final dateB = timestampB.toDate();
            return dateA.compareTo(dateB);
          });

          if (allDocs.isEmpty) {
            return const Center(child: Text('Nenhum evento encontrado.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: allDocs.length,
            itemBuilder: (context, index) {
              final eventDoc = allDocs[index];
              final eventData = eventDoc.data() as Map<String, dynamic>;
              final status = _getEventStatus(eventData);
              final isPoll = eventData['isPoll'] ?? false;

              return FutureBuilder<String>(
                future: _getGroupName(eventData['groupId'] ?? ''),
                builder: (context, groupNameSnapshot) {
                  final groupName = groupNameSnapshot.data ?? 'A carregar...';
                  return _EventListCard(
                    eventId: eventDoc.id,
                    eventData: eventData,
                    groupName: groupName,
                    status: status,
                    isPoll: isPoll,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _EventListCard extends StatelessWidget {
  final String eventId;
  final Map<String, dynamic> eventData;
  final String groupName;
  final AttendeeStatus status;
  final bool isPoll;

  const _EventListCard({
    required this.eventId,
    required this.eventData,
    required this.groupName,
    required this.status,
    required this.isPoll,
  });

  @override
  Widget build(BuildContext context) {
    String formattedDate;
    final timestamp = (isPoll
        ? eventData['votingDeadline']
        : eventData['eventDate']) as Timestamp?;
    if (timestamp != null) {
      formattedDate =
          DateFormat("dd/MM/yyyy", 'pt_BR').format(timestamp.toDate());
    } else {
      formattedDate = "Data a definir";
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.0),
        onTap: () {
          // Alterado para eventDetail, pois eventRecord é para depois do evento
          Navigator.pushNamed(context, AppRoutes.eventRecord, arguments: {
            'eventId': eventId,
            'groupName': groupName,
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupName,
                      style: const TextStyle(
                          color: corSecundaria,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      eventData['name'] ?? 'Nome do Evento',
                      style:
                          const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                            isPoll
                                ? Icons.poll_outlined
                                : Icons.calendar_today_outlined,
                            color: Colors.grey,
                            size: 14),
                        const SizedBox(width: 4),
                        Text(
                          isPoll
                              ? 'Votação até $formattedDate'
                              : formattedDate,
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              StatusTag(status: status, customText: isPoll ? "Votação" : null),
            ],
          ),
        ),
      ),
    );
  }
}