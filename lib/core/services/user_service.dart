import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
}