import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Verifica se um utilizador existe no Firestore e, se não, cria um novo documento.
  ///
  /// [name] (opcional) é o nome fornecido durante o cadastro, que tem prioridade
  /// sobre o `displayName` do Firebase Auth, que pode estar desatualizado.
  Future<void> checkAndCreateUser(User user, {String? name}) async {
    try {
      final userDocRef = _firestore.collection('users').doc(user.uid);
      final docSnapshot = await userDocRef.get();
      if (!docSnapshot.exists) {
        // Lógica de prioridade para o nome:
        // 1. Nome passado do ecrã de registro (o mais fiável).
        // 2. Nome do 'displayName' do provider (ex: Google).
        // 3. Fallback.
        final String finalName = (name?.isNotEmpty == true)
          ? name!
          : (user.displayName ?? 'Utilizador Sem Nome');

        await userDocRef.set({
          'name': finalName,
          'email': user.email ?? '',
          'createdAt': Timestamp.now(),
          'status': 'livre',
          'photoUrl': '',
        });
        debugPrint(
            "[UserService] Documento do utilizador criado com SUCESSO com o nome: $finalName");
      } else {
        debugPrint("[UserService] Perfil JÁ EXISTE. Nenhuma ação necessária.");
      }
    } catch (e) {
      debugPrint(
          "[UserService ERRO] Ocorreu um erro ao verificar ou criar o utilizador: $e");
    }
  }

  /// Salva o token FCM do dispositivo no documento do utilizador no Firestore.
  Future<void> saveUserFCMToken(String token) async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userDocRef = _firestore.collection('users').doc(currentUser.uid);

    await userDocRef.update({
      'fcmTokens': FieldValue.arrayUnion([token])
    });
  }

  /// Obtém um Stream para o documento do utilizador no Firestore.
  /// Usado pela tela de perfil para ouvir mudanças em tempo real.
  Stream<DocumentSnapshot> getUserStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  /// Atualiza o nome do utilizador no Firestore e no Firebase Auth.
  Future<void> updateUserName(String uid, String newName) async {
    if (newName.isEmpty) throw Exception('Nome não pode estar vazio');

    try {
      await _firestore.collection('users').doc(uid).update({'name': newName});

      if (_auth.currentUser?.uid == uid) {
        await _auth.currentUser?.updateDisplayName(newName);
      }

      debugPrint("[UserService] Nome atualizado para: $newName");
    } catch (e) {
      debugPrint("[UserService] Erro ao atualizar nome: $e");
      rethrow;
    }
  }

  /// Envia e-mail de verificação para o novo endereço.
  /// O e-mail no Firestore/Auth só é atualizado após o utilizador clicar no link.
  Future<void> updateUserEmail(String uid, String newEmail) async {
    if (newEmail.isEmpty) throw Exception('Email não pode estar vazio');

    try {
      if (_auth.currentUser?.uid == uid) {
        await _auth.currentUser?.verifyBeforeUpdateEmail(newEmail);
      }

      debugPrint("[UserService] E-mail de verificação enviado para: $newEmail");
    } catch (e) {
      debugPrint("[UserService] Erro ao enviar verificação de email: $e");
      rethrow;
    }
  }

  /// Atualiza a senha do utilizador no Firebase Auth.
  Future<void> updateUserPassword(String newPassword) async {
    if (newPassword.isEmpty) throw Exception('Senha não pode estar vazia');
    if (newPassword.length < 6) throw Exception('Senha deve ter pelo menos 6 caracteres');

    try {
      await _auth.currentUser?.updatePassword(newPassword);
      debugPrint("[UserService] Senha atualizada com sucesso");
    } catch (e) {
      debugPrint("[UserService] Erro ao atualizar senha: $e");
      rethrow;
    }
  }

  /// Atualiza o status do utilizador no Firestore.
  Future<void> updateUserStatus(String uid, String status) async {
    if (status.isEmpty) throw Exception('Status não pode estar vazio');

    try {
      await _firestore.collection('users').doc(uid).update({'status': status});
      debugPrint("[UserService] Status atualizado para: $status");
    } catch (e) {
      debugPrint("[UserService] Erro ao atualizar status: $e");
      rethrow;
    }
  }

  /// Atualiza a URL da foto de perfil no Firestore e no Firebase Auth.
  Future<void> updateUserPhotoUrl(String uid, String photoUrl) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({'photoUrl': photoUrl});

      if (_auth.currentUser?.uid == uid) {
        await _auth.currentUser?.updatePhotoURL(photoUrl);
      }

      debugPrint("[UserService] Foto atualizada");
    } catch (e) {
      debugPrint("[UserService] Erro ao atualizar foto: $e");
      rethrow;
    }
  }
}
