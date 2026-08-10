import 'dart:io';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadEventRecordImage(String eventId, File imageFile) async {
    try {
      final ref = _storage.ref().child('event_records').child('$eventId.jpg');
      final TaskSnapshot snapshot = await ref.putFile(imageFile);
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint("Erro ao fazer upload da imagem: $e");
      rethrow;
    }
  }

  Future<void> updateEventRecord(String eventId, String recordText,
      {String? imageUrl}) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    final dataToUpdate = <String, dynamic>{
      'record': recordText,
    };
    if (imageUrl != null) {
      dataToUpdate['recordImageUrl'] = imageUrl;
    }
    await eventRef.update(dataToUpdate);
  }

  Future<void> deleteEvent(String eventId) async {
    await _firestore.collection('events').doc(eventId).delete();
  }

  Stream<QuerySnapshot> getAllEventsForGroup(String groupId) {
    return _firestore
        .collection('events')
        .where('groupId', isEqualTo: groupId)
        .snapshots();
  }

  Stream<QuerySnapshot> getAllEventsForUserStream() {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();
    return _firestore
        .collection('events')
        .where('invitedUids', arrayContains: currentUser.uid)
        .snapshots();
  }

  Future<EventDetailsBundle> getEventDetailsWithAttendees(
      String eventId) async {
    try {
      final eventDoc = await _firestore.collection('events').doc(eventId).get();
      if (!eventDoc.exists) throw Exception('Evento não encontrado.');
      final eventData = eventDoc.data()!;
      final groupId = eventData['groupId'];
      DocumentSnapshot? groupDoc;
      if (groupId != null) {
        groupDoc = await _firestore.collection('groups').doc(groupId).get();
      }
      final groupData = groupDoc?.data() as Map<String, dynamic>?;
      final memberSkillLevels =
          groupData?['memberSkillLevels'] as Map<String, dynamic>? ?? {};
      List<String> safeListFrom(dynamic data) {
        if (data == null) return [];
        if (data is List) {
          return List<String>.from(data.map((item) => item.toString()));
        }
        return [];
      }

      final invitedUids = safeListFrom(eventData['invitedUids']);
      final confirmedUids = safeListFrom(eventData['confirmedUids']);
      final declinedUids = safeListFrom(eventData['declinedUids']);

      final List<PollOption> pollOptions = [];
      if (eventData['isPoll'] == true && eventData['pollOptions'] is List) {
        for (var optionData in eventData['pollOptions']) {
          pollOptions.add(PollOption(
            dateTime: (optionData['dateTime'] as Timestamp).toDate(),
            votes: List<String>.from(optionData['votes'] ?? []),
          ));
        }
      }

      if (invitedUids.isEmpty) {
        return EventDetailsBundle(
            eventData: eventData,
            attendees: [],
            groupDoc: groupDoc,
            pollOptions: pollOptions);
      }
      final usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: invitedUids)
          .get();
      final attendees = usersSnapshot.docs.map((doc) {
        final user = AppUser(
            uid: doc.id, name: doc.data()['name'] ?? 'Nome desconhecido');
        AttendeeStatus status;
        if (confirmedUids.contains(user.uid)) {
          status = AttendeeStatus.confirmed;
        } else if (declinedUids.contains(user.uid)) {
          status = AttendeeStatus.declined;
        } else {
          status = AttendeeStatus.pending;
        }
        final skillLevel = memberSkillLevels[user.uid] as int? ?? 50;
        return EventAttendee(
            user: user, status: status, skillLevel: skillLevel);
      }).toList();
      return EventDetailsBundle(
          eventData: eventData,
          attendees: attendees,
          groupDoc: groupDoc,
          pollOptions: pollOptions);
    } catch (e) {
      debugPrint("Erro ao buscar detalhes do evento: $e");
      rethrow;
    }
  }

  Future<void> updateAttendanceStatus(
      String eventId, AttendeeStatus newStatus) {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("Utilizador não autenticado.");
    final eventRef = _firestore.collection('events').doc(eventId);
    if (newStatus == AttendeeStatus.confirmed) {
      return eventRef.update({
        'confirmedUids': FieldValue.arrayUnion([currentUser.uid]),
        'declinedUids': FieldValue.arrayRemove([currentUser.uid]),
      });
    } else {
      return eventRef.update({
        'confirmedUids': FieldValue.arrayRemove([currentUser.uid]),
        'declinedUids': FieldValue.arrayUnion([currentUser.uid]),
      });
    }
  }

  Future<void> castVoteOnPoll(
      String eventId, DateTime optionDateTime, bool isAddingVote) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("Utilizador não autenticado.");
    final eventRef = _firestore.collection('events').doc(eventId);
    final eventDoc = await eventRef.get();
    if (!eventDoc.exists) throw Exception("Evento não encontrado.");
    final eventData = eventDoc.data()!;
    final List<dynamic> pollOptions =
        List.from(eventData['pollOptions'] ?? []);
    final optionTimestamp = Timestamp.fromDate(optionDateTime);
    bool found = false;
    for (int i = 0; i < pollOptions.length; i++) {
      if (pollOptions[i]['dateTime'] == optionTimestamp) {
        final votes = List<String>.from(pollOptions[i]['votes'] ?? []);
        if (isAddingVote) {
          if (!votes.contains(currentUser.uid)) votes.add(currentUser.uid);
        } else {
          votes.remove(currentUser.uid);
        }
        pollOptions[i]['votes'] = votes;
        found = true;
        break;
      }
    }
    if (found) {
      await eventRef.update({'pollOptions': pollOptions});
    } else {
      throw Exception("Opção da enquete não encontrada.");
    }
  }

  Future<void> finalizePoll(String eventId) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    final eventDoc = await eventRef.get();
    if (!eventDoc.exists) throw Exception("Evento não encontrado.");
    final eventData = eventDoc.data()!;
    final List<dynamic> pollOptionsData = eventData['pollOptions'] ?? [];
    if (pollOptionsData.isEmpty) {
      throw Exception("Não há opções na enquete para finalizar.");
    }

    final pollOptions = pollOptionsData.map((data) {
      return PollOption(
        dateTime: (data['dateTime'] as Timestamp).toDate(),
        votes: List<String>.from(data['votes'] ?? []),
      );
    }).toList();

    int maxVotes = -1;
    for (var option in pollOptions) {
      if (option.votes.length > maxVotes) {
        maxVotes = option.votes.length;
      }
    }
    if (maxVotes <= 0) {
      pollOptions.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      await eventRef.update({
        'eventDate': Timestamp.fromDate(pollOptions.first.dateTime),
        'isPoll': false,
      });
      return;
    }

    final List<PollOption> winningOptions =
        pollOptions.where((option) => option.votes.length == maxVotes).toList();
    DateTime finalDate;
    if (winningOptions.length == 1) {
      finalDate = winningOptions.first.dateTime;
    } else {
      winningOptions.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      finalDate = winningOptions.first.dateTime;
    }

    await eventRef.update({
      'eventDate': Timestamp.fromDate(finalDate),
      'isPoll': false,
    });
  }

  Future<void> addMembersToEvent(
      String eventId, List<String> newMemberIds) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    await eventRef.update({
      'invitedUids': FieldValue.arrayUnion(newMemberIds),
    });
  }

  Future<void> updateEventConfig({
    required String eventId,
    String? location,
    DateTime? eventDateTime,
    String? playersPerTeam,
    String? drawMethod,
    int? eventDurationMinutes,
    bool? isRecurring,
  }) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    final Map<String, dynamic> dataToUpdate = {};
    if (location != null) dataToUpdate['location'] = location;
    if (eventDateTime != null) {
      dataToUpdate['eventDate'] = Timestamp.fromDate(eventDateTime);
    }
    if (playersPerTeam != null) {
      dataToUpdate['playersPerTeam'] = playersPerTeam;
    }
    if (drawMethod != null) dataToUpdate['drawMethod'] = drawMethod;
    if (eventDurationMinutes != null) {
      dataToUpdate['eventDurationMinutes'] = eventDurationMinutes;
    }
    if (isRecurring != null) dataToUpdate['isRecurring'] = isRecurring;
    if (dataToUpdate.isNotEmpty) {
      await eventRef.update(dataToUpdate);
    }
  }

  Future<List<String>> getLastEventInvitedMembers(String groupId) async {
    try {
      final eventSnapshot = await _firestore
          .collection('events')
          .where('groupId', isEqualTo: groupId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (eventSnapshot.docs.isEmpty) return [];
      final lastEventData = eventSnapshot.docs.first.data();
      return List<String>.from(lastEventData['invitedUids'] ?? []);
    } catch (e) {
      debugPrint("Erro ao buscar convidados do último evento: $e");
      return [];
    }
  }

  Future<void> createEvent({
    required String groupId,
    required String eventName,
    required String location,
    required List<String> invitedMemberIds,
    required DateTime confirmationDeadline,
    DateTime? votingDeadline,
    DateTime? eventDateTime,
    List<DateTime>? pollOptions,
    String? playersPerTeam,
    String? drawMethod,
    bool isRecurring = false,
    int eventDurationMinutes = 120,
  }) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("Utilizador não está logado.");

    final eventRef = _firestore.collection('events').doc();

    final Map<String, dynamic> dataToSave = {
      'groupId': groupId,
      'name': eventName,
      'location': location,
      'confirmationDeadline': Timestamp.fromDate(confirmationDeadline),
      'votingDeadline':
          votingDeadline != null ? Timestamp.fromDate(votingDeadline) : null,
      'invitedUids': invitedMemberIds,
      'confirmedUids': [],
      'declinedUids': [],
      'creatorId': currentUser.uid,
      'createdAt': Timestamp.now(),
      'playersPerTeam': playersPerTeam,
      'drawMethod': drawMethod,
      'eventDurationMinutes': eventDurationMinutes,
      'teams': {},
      'isPoll': pollOptions != null && pollOptions.isNotEmpty,
      'eventDate':
          eventDateTime != null ? Timestamp.fromDate(eventDateTime) : null,
      'isRecurring': isRecurring,
      'recurrenceRootId': eventRef.id,
      'recurrenceParentId': null,
      'recurrenceNextEventId': null,
      'recurrenceNextCreatedAt': null,
    };

    if (pollOptions != null && pollOptions.isNotEmpty) {
      dataToSave['pollOptions'] = pollOptions.map((dt) {
        return {'dateTime': Timestamp.fromDate(dt), 'votes': []};
      }).toList();
    }

    await eventRef.set(dataToSave);
  }

  Stream<int> getUpcomingEventsCount(String groupId) {
    try {
      return _firestore
          .collection('events')
          .where('groupId', isEqualTo: groupId)
          .snapshots()
          .map((snapshot) {
            // Filtra eventos com eventDate válida (pode não ter sido definida ainda)
            final upcomingEvents = snapshot.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final eventDate = data['eventDate'];
              
              // Se não tiver eventDate, é um evento em votação de datas
              if (eventDate == null) return true;
              
              // Se tiver, verifica se ainda não passou
              if (eventDate is Timestamp) {
                return eventDate.toDate().isAfter(DateTime.now());
              }
              return false;
            }).toList();
            
            return upcomingEvents.length;
          });
    } catch (e) {
      debugPrint("Erro ao buscar contagem de eventos: $e");
      return Stream.value(0);
    }
  }
}