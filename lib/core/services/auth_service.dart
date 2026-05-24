import 'package:app_volei/core/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId:
        '972292198347-hngku8ahg833rdhnepeabvuqsunugej2.apps.googleusercontent.com',
  );
  // Instancia o novo UserService
  final UserService _userService = UserService();

  // Método de cadastro com logging e tratamento de erro aprimorados
  Future<User?> signUpWithEmailAndPassword(
      String name, String email, String password) async {
    User? user;
    try {
      final UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      user = userCredential.user;

      if (user != null) {
        await user.updateDisplayName(name);
        await _userService.checkAndCreateUser(user, name: name);
      }

      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint("Erro no FirebaseAuth: ${e.code} - ${e.message}");
      throw e;
    } catch (e) {
      debugPrint("Erro ao salvar dados ou outro erro: $e");
      // Se a escrita no Firestore falhar, deletamos o usuário recém-criado
      if (user != null) {
        await user.delete();
        debugPrint("Usuário fantasma deletado devido a erro subsequente.");
      }
      throw Exception(
          'Não foi possível completar o cadastro. Tente novamente.');
    }
  }

  // Método de login com E-mail e Senha
  Future<User?> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      final UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Apenas para garantir que o perfil existe no Firestore
      if (userCredential.user != null) {
         await _userService.checkAndCreateUser(userCredential.user!);
      }
      
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      debugPrint("Erro no login com E-mail/Senha (Firebase): ${e.message}");
      throw e;
    } catch (e) {
      debugPrint("Erro inesperado no login com E-mail/Senha: $e");
      throw Exception('Ocorreu um erro inesperado.');
    }
  }

  // Método de login com Google (CORRIGIDO)
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      
      final User? user = userCredential.user;

      // ---- AJUSTE AQUI ----
      // Chama o UserService centralizado
      if (user != null) {
        await _userService.checkAndCreateUser(user);
      }
      // ---- FIM DO AJUSTE ----

      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint("Erro no login com Google (Firebase): ${e.message}");
      return null;
    } catch (e) {
      debugPrint("Erro inesperado no login com Google: $e");
      return null;
    }
  }

  // Método de login com Apple (CORRIGIDO)
  Future<User?> signInWithApple() async {
    if (kIsWeb) {
      debugPrint("Login com Apple não é suportado na web.");
      return null;
    }

    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final OAuthCredential oAuthCredential =
          OAuthProvider("apple.com").credential(
        idToken: credential.identityToken,
        accessToken: credential.authorizationCode,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(oAuthCredential);

      final User? user = userCredential.user;

      // ---- AJUSTE AQUI ----
      if (user != null) {
        await _userService.checkAndCreateUser(user);
      }
      // ---- FIM DO AJUSTE ----

      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint("Erro no login com Apple (Firebase): ${e.message}");
      return null;
    } catch (e) {
      debugPrint("Erro inesperado no login com Apple: $e");
      return null;
    }
  }

  // Método para fazer logout
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    // Adicionar signOut do Facebook aqui quando implementar
    await _auth.signOut();
  }
}