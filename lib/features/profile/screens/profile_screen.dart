import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/core/services/auth_service.dart';
import 'package:app_volei/core/services/user_service.dart'; // <-- IMPORTADO
import 'package:cloud_firestore/cloud_firestore.dart'; // <-- IMPORTADO
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final UserService userService = UserService(); // <-- INSTANCIADO

    // Caso algo muito estranho aconteça e o usuário não esteja logado
    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meu Perfil')),
        body: const Center(
          child: Text('Erro: Usuário não encontrado.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Meu Perfil', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
      ),
      // *** CORREÇÃO AQUI ***
      // Usa um StreamBuilder para ouvir o documento do usuário no Firestore
      body: StreamBuilder<DocumentSnapshot>(
        stream: userService.getUserStream(currentUser.uid),
        builder: (context, snapshot) {
          // Estado de carregamento
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Estado de erro
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar o perfil.'));
          }
          // Se não houver dados (usuário não existe no Firestore, o que não deve acontecer)
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: CircularProgressIndicator());
        }

          // Obtém os dados do Firestore
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final String name = userData['name'] ?? 'Usuário';
          final String email = userData['email'] ?? 'Sem e-mail';
          final String initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: corPrincipal.withOpacity(0.1),
                      child: Text(
                        initial, // <-- Usa a inicial do Firestore
                        style: const TextStyle(
                            color: corPrincipal, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(name, // <-- Usa o nome do Firestore
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle:
                        Text(email), // <-- Usa o e-mail do Firestore
                  ),
                ),
                const Spacer(), // Empurra o botão para o fundo
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('Sair da Conta'),
                    onPressed: () async {
                      await authService.signOut();
                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                            context, AppRoutes.authWrapper, (route) => false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}