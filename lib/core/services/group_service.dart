import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> createGroup(String groupName, String description) async {
    final User? currentUser = _auth.currentUser;
// ... (resto do seu ficheiro database_service.dart)
    if (currentUser == null) {
      throw Exception("Utilizador não está logado para criar um grupo.");
    }
    await _firestore.collection('groups').add({
      'name': groupName,
      'description': description,
      'ownerId': currentUser.uid,
      'members': [currentUser.uid],
      'admins': [],
      'createdAt': Timestamp.now(),
      'memberSkillLevels': {currentUser.uid: 50},
    });
  }

  Future<void> updateUserSkillLevel(
      String groupId, String memberId, int skillLevel) async {
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'memberSkillLevels.$memberId': skillLevel,
    });
  }

  Stream<QuerySnapshot> getGroupsForUser() {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();
    return _firestore
        .collection('groups')
        .where('members', arrayContains: currentUser.uid)
        .snapshots()
        .map((snapshot) {
          // Ordena localmente por createdAt (descendente)
          final docs = snapshot.docs.toList();
          docs.sort((a, b) {
            final aDate = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            final bDate = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            return (bDate?.toDate() ?? DateTime(2000))
                .compareTo(aDate?.toDate() ?? DateTime(2000));
          });
          return _createFilteredSnapshot(snapshot, docs);
        });
  }

  /// Helper para criar um snapshot com documentos reordenados
  QuerySnapshot _createFilteredSnapshot(
      QuerySnapshot original, List<DocumentSnapshot> docs) {
    // Retorna um snapshot com os docs reordenados
    return _ReorderedQuerySnapshot(original, docs);
  }

  Stream<DocumentSnapshot> getGroupDetails(String groupId) {
    return _firestore.collection('groups').doc(groupId).snapshots();
  }

  Future<List<AppUser>> getGroupMembers(String groupId) async {
    try {
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return [];
      final memberIds = List<String>.from(groupDoc.data()?['members'] ?? []);
      if (memberIds.isEmpty) return [];
      final usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: memberIds)
          .get();
      return usersSnapshot.docs.map((doc) {
        final data = doc.data();
        return AppUser(uid: doc.id, name: data['name'] ?? 'Nome desconhecido');
      }).toList();
    } catch (e) {
      debugPrint("Erro ao buscar membros do grupo: $e");
      return [];
    }
  }

  Future<List<GroupMember>> getGroupMembersWithRoles(String groupId) async {
    try {
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return [];
      final groupData = groupDoc.data()!;
      final ownerId = groupData['ownerId'] as String?;
      final memberIds = List<String>.from(groupData['members'] ?? []);
      final adminIds = List<String>.from(groupData['admins'] ?? []);
      final memberSkillLevels =
          groupData['memberSkillLevels'] as Map<String, dynamic>? ?? {};

      if (memberIds.isEmpty) return [];
      final usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: memberIds)
          .get();
      final members = usersSnapshot.docs.map((doc) {
        final user =
            AppUser(uid: doc.id, name: doc.data()['name'] ?? 'Desconhecido');
        MemberRole role = MemberRole.member;
        if (user.uid == ownerId) {
          role = MemberRole.owner;
        } else if (adminIds.contains(user.uid)) {
          role = MemberRole.admin;
        }
        final skillLevel = memberSkillLevels[user.uid] as int? ?? 50;

        return GroupMember(user: user, role: role, skillLevel: skillLevel);
      }).toList();
      members.sort((a, b) => a.role.index.compareTo(b.role.index));
      return members;
    } catch (e) {
      debugPrint("Erro ao buscar membros com papéis: $e");
      return [];
    }
  }

  Future<void> removeMemberFromGroup(String groupId, String memberId) async {
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'members': FieldValue.arrayRemove([memberId]),
      'admins': FieldValue.arrayRemove([memberId]),
      'memberSkillLevels.$memberId': FieldValue.delete(),
    });
  }

  Future<void> promoteToAdmin(String groupId, String memberId) async {
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'admins': FieldValue.arrayUnion([memberId]),
    });
  }

  Future<void> demoteFromAdmin(String groupId, String memberId) async {
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'admins': FieldValue.arrayRemove([memberId]),
    });
  }

  Future<void> leaveGroup(String groupId) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("Utilizador não autenticado.");
    final groupRef = _firestore.collection('groups').doc(groupId);
    final groupDoc = await groupRef.get();
    if (!groupDoc.exists) throw Exception("Grupo não encontrado.");
    final ownerId = groupDoc.data()?['ownerId'];
    if (currentUser.uid == ownerId) {
      throw Exception(
          "O dono não pode sair do grupo. Você pode apagar o grupo.");
    }
    await groupRef.update({
      'members': FieldValue.arrayRemove([currentUser.uid]),
      'admins': FieldValue.arrayRemove([currentUser.uid]),
      'memberSkillLevels.${currentUser.uid}': FieldValue.delete(),
    });
  }

  Future<void> transferOwnership(String groupId, String newOwnerId) async {
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'ownerId': newOwnerId,
      'admins': FieldValue.arrayUnion([newOwnerId]),
    });
  }

  Future<void> deleteGroup(String groupId) async {
    await _firestore.collection('groups').doc(groupId).delete();
  }

  Future<void> joinGroup(String groupId) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("Utilizador não autenticado.");
    final groupRef = _firestore.collection('groups').doc(groupId);
    await groupRef.update({
      'members': FieldValue.arrayUnion([currentUser.uid]),
      'memberSkillLevels.${currentUser.uid}': 50,
    });
  }

  Future<void> shareGroupInvite(String groupId, String groupName) async {
    const String yourDomain = "gerador-de-times-volei.web.app";
    final String inviteLink = "https://$yourDomain/convite?groupId=$groupId";
    final String text =
        "Entre no meu grupo de Volei: '$groupName'! Entre pelo link: $inviteLink";
    await Share.share(text);
  }
}

/// Wrapper para QuerySnapshot com documentos reordenados
class _ReorderedQuerySnapshot implements QuerySnapshot {
  final QuerySnapshot _original;
  final List<DocumentSnapshot> _reorderedDocs;

  _ReorderedQuerySnapshot(this._original, this._reorderedDocs);

  @override
  List<QueryDocumentSnapshot> get docs => _reorderedDocs.cast<QueryDocumentSnapshot>();

  @override
  int get size => _reorderedDocs.length;

  @override
  bool get empty => _reorderedDocs.isEmpty;

  @override
  List<DocumentChange> get docChanges => _original.docChanges;

  @override
  SnapshotMetadata get metadata => _original.metadata;
}