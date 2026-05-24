import 'package:app_volei/features/groups/widgets/create_group_sheet.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/features/groups/widgets/group_card.dart';
import 'package:app_volei/app/utils/pending_invite.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class GroupScreen extends StatefulWidget {
  const GroupScreen({super.key});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  final GroupService _groupService = GroupService();
  final EventService _eventService = EventService();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _checkForPendingInvite();
  }

  void _checkForPendingInvite() {
    if (PendingInvite.inviteUri != null) {
      final uriToHandle = PendingInvite.inviteUri!;
      PendingInvite.inviteUri = null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _handleDeepLink(uriToHandle);
        }
      });
    }
  }

  void _handleDeepLink(Uri deepLink) {
    Navigator.pushNamed(context, deepLink.toString());
  }

  void _showCreateGroupBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return CreateGroupSheet(groupService: _groupService);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corBranca,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: TextField(
          decoration: InputDecoration(
            hintText: 'Pesquisar Grupos...',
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Text(
              'Meus Grupos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
              child: StreamBuilder<QuerySnapshot>(
            stream: _groupService.getGroupsForUser(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(child: Text('Erro ao carregar os grupos.'));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                    child: Text('Você ainda não participa de nenhum grupo.'));
              }

              final groups = snapshot.data!.docs;

              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final groupData =
                      groups[index].data() as Map<String, dynamic>;
                  final String groupId = groups[index].id;
                  final String groupName = groupData['name'] ?? 'Nome do Grupo';

                  final String ownerId = groupData['ownerId'] as String? ?? '';
                  final List<String> adminIds =
                      List<String>.from(groupData['admins'] ?? []);
                  final bool isAdmin = (_currentUser?.uid == ownerId) ||
                      adminIds.contains(_currentUser?.uid);
                  final int memberCount =
                      (groupData['members'] as List?)?.length ?? 0;

                  return StreamBuilder<int>(
                    stream: _eventService.getUpcomingEventsCount(groupId),
                    builder: (context, eventSnapshot) {
                      if (eventSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (eventSnapshot.hasError) {
                        return const Center(
                            child: Text('Erro ao carregar os eventos.'));
                      }

                      final int eventCount =
                          eventSnapshot.hasData ? eventSnapshot.data! : 0;

                      return GroupCard(
                        groupId: groupId,
                        groupName: groupName,
                        memberCount: memberCount,
                        eventCount: eventCount,
                        borderColor: isAdmin ? corPrincipal : corSecundaria,
                        tagColor: isAdmin ? corPrincipal : corSecundaria,
                        tagText: isAdmin ? 'ADMIN' : 'MEMBRO',
                        events: const [],
                        buttonColor: isAdmin ? corPrincipal : corSecundaria,
                      );
                    },
                  );
                },
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 16),
              );
            },
          )),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        shape: const CircleBorder(),
        onPressed: _showCreateGroupBottomSheet,
        backgroundColor: corPrincipal,
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}