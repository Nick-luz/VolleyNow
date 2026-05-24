import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/utils/pending_invite.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class JoinGroupScreen extends StatefulWidget {
  final String groupId;
  const JoinGroupScreen({super.key, required this.groupId});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final GroupService _groupService = GroupService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  late Future<DocumentSnapshot> _groupDetailsFuture;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _groupDetailsFuture = _groupService.getGroupDetails(widget.groupId).first;
  }

  Future<void> _joinGroup(String groupName) async {
    setState(() => _isLoading = true);
    try {
      await _groupService.joinGroup(widget.groupId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Você entrou no grupo com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );

        PendingInvite.inviteUri = null; // Limpa o link de convite pendente
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.navigation, (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao entrar no grupo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Convite de Grupo'),
        backgroundColor: corPrincipal,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: _groupDetailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Erro: Não foi possível carregar os dados do grupo.'),
            );
          }

          final groupData = snapshot.data!.data() as Map<String, dynamic>;
          final groupName = groupData['name'] ?? 'um grupo';
          final groupDescription = groupData['description'] as String?;
          final List<String> memberList =
              List<String>.from(groupData['members'] ?? []);
          final int memberCount = memberList.length;
          final bool isAlreadyMember =
              _currentUserId != null && memberList.contains(_currentUserId);

          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Você foi convidado para entrar no grupo:',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  groupName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: corPrincipal,
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                if (groupDescription != null && groupDescription.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      groupDescription,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey[700],
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.group, color: Colors.grey[700]),
                    const SizedBox(width: 8),
                    Text(
                      '$memberCount ${memberCount == 1 ? 'membro' : 'membros'}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey[700],
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // --- LÓGICA CONDICIONAL ADICIONADA ---
                if (isAlreadyMember) ...[
                  Text(
                    'Você já é membro deste grupo!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        color: corConfirmado,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        PendingInvite.inviteUri = null; // Limpa o convite
                        Navigator.pushNamedAndRemoveUntil(
                            context, AppRoutes.navigation, (route) => false);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: corPrincipal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Ir para o App'),
                    ),
                  ),
                ] else ...[
                  // Lógica original para entrar no grupo
                  const Text(
                    'Deseja aceitar o convite?',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _joinGroup(groupName),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: corPrincipal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Entrar no Grupo'),
                    ),
                  ),
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            PendingInvite.inviteUri = null;
                            Navigator.pushNamedAndRemoveUntil(
                                context, AppRoutes.navigation, (route) => false);
                          },
                    child: const Text('Recusar'),
                  ),
                ]
              ],
            ),
          );
        },
      ),
    );
  }
}