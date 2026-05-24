import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_volei/app/theme/app_colors.dart';


class GroupMembersScreen extends StatefulWidget {
  final String groupId;

  const GroupMembersScreen({super.key, required this.groupId});

  @override
  State<GroupMembersScreen> createState() => _GroupMembersScreenState();
}

class _GroupMembersScreenState extends State<GroupMembersScreen> {
  final GroupService _groupService = GroupService();
  late Future<List<GroupMember>> _membersFuture;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  void _loadMembers() {
    _membersFuture = _groupService.getGroupMembersWithRoles(widget.groupId);
  }

  Future<void> _showSkillLevelDialog(GroupMember member) async {
    int? newSkillLevel = await showDialog<int>(
      context: context,
      builder: (context) => _SkillLevelDialog(
        memberName: member.user.name,
        initialSkill: member.skillLevel,
      ),
    );

    if (newSkillLevel != null) {
      _executeAction(
          () => _groupService.updateUserSkillLevel(
              widget.groupId, member.user.uid, newSkillLevel),
          'Nível de habilidade atualizado.',
          'Erro ao atualizar o nível.');
    }
  }

  Future<void> _removeMember(String memberId) async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Remover Membro',
        content: 'Tem a certeza de que deseja remover este membro do grupo?',
        confirmText: 'Remover');
    if (confirm) {
      _executeAction(
          () => _groupService.removeMemberFromGroup(widget.groupId, memberId),
          'Membro removido com sucesso.',
          'Erro ao remover membro.');
    }
  }

  Future<void> _promoteToAdmin(String memberId) async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Promover a Admin',
        content:
            'Tem a certeza de que deseja promover este membro a administrador?',
        confirmText: 'Promover');
    if (confirm) {
      _executeAction(
          () => _groupService.promoteToAdmin(widget.groupId, memberId),
          'Membro promovido a admin com sucesso.',
          'Erro ao promover membro.');
    }
  }

  Future<void> _demoteFromAdmin(String memberId) async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Rebaixar para Membro',
        content:
            'Tem a certeza de que deseja rebaixar este administrador para membro comum?',
        confirmText: 'Rebaixar');
    if (confirm) {
      _executeAction(
          () => _groupService.demoteFromAdmin(widget.groupId, memberId),
          'Administrador rebaixado para membro.',
          'Erro ao rebaixar administrador.');
    }
  }

  Future<void> _leaveGroup() async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Sair do Grupo',
        content: 'Tem a certeza de que deseja sair deste grupo?',
        confirmText: 'Sair');
    if (confirm) {
      _executeAction(() => _groupService.leaveGroup(widget.groupId),
          'Você saiu do grupo com sucesso.', 'Erro ao sair do grupo.',
          popNavigator: true);
    }
  }

  Future<void> _transferOwnership(String newOwnerId) async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Transferir Dono',
        content:
            'Tem a certeza de que deseja transferir a propriedade deste grupo? Esta ação não pode ser desfeita.',
        confirmText: 'Transferir');
    if (confirm) {
      _executeAction(
          () => _groupService.transferOwnership(widget.groupId, newOwnerId),
          'Propriedade do grupo transferida com sucesso.',
          'Erro ao transferir propriedade.');
    }
  }

  Future<void> _deleteGroup() async {
    final bool confirm = await _showConfirmationDialog(
        title: 'Apagar Grupo',
        content:
            'Tem a certeza de que deseja apagar este grupo? Todos os eventos e dados associados serão perdidos permanentemente.',
        confirmText: 'Apagar');
    if (confirm) {
      _executeAction(() => _groupService.deleteGroup(widget.groupId),
          'Grupo apagado com sucesso.', 'Erro ao apagar grupo.',
          popNavigator: true);
    }
  }

  Future<void> _executeAction(Future<void> Function() action,
      String successMessage, String errorMessagePrefix,
      {bool popNavigator = false}) async {
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: Colors.green,
          ),
        );
        if (popNavigator) {
          int count = 0;
          Navigator.of(context).popUntil((_) => count++ >= 2);
        } else {
          setState(() {
            _loadMembers();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '$errorMessagePrefix: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _showConfirmationDialog(
      {required String title,
      required String content,
      required String confirmText}) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child:
                    Text(confirmText, style: const TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Membros do Grupo',
            style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          FutureBuilder<List<GroupMember>>(
              future: _membersFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final members = snapshot.data!;
                final currentUserAsMember = members.firstWhere(
                    (m) => m.user.uid == _currentUserId,
                    orElse: () => GroupMember(
                        user: AppUser(uid: '', name: ''),
                        role: MemberRole.member,
                        skillLevel: 0));
                if (currentUserAsMember.role == MemberRole.owner) {
                  return IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    onPressed: _deleteGroup,
                  );
                }
                return const SizedBox.shrink();
              }),
        ],
      ),
      body: FutureBuilder<List<GroupMember>>(
        future: _membersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar membros.'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Nenhum membro encontrado.'));
          }

          final members = snapshot.data!;
          final currentUserAsMember = members.firstWhere(
              (m) => m.user.uid == _currentUserId,
              orElse: () => GroupMember(
                  user: AppUser(uid: '', name: ''),
                  role: MemberRole.member,
                  skillLevel: 0));

          final bool isCurrentUserOwner =
              currentUserAsMember.role == MemberRole.owner;
          final bool isCurrentUserAdmin =
              currentUserAsMember.role == MemberRole.admin;

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: members.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final bool canManageThisMember = isCurrentUserOwner ||
                        (isCurrentUserAdmin &&
                            member.role == MemberRole.member);

                    return ListTile(
                      onTap: canManageThisMember
                          ? () => _showSkillLevelDialog(member)
                          : null,
                      leading: CircleAvatar(
                        backgroundColor: corPrincipal.withOpacity(0.1),
                        child: Text(
                          member.user.name.isNotEmpty
                              ? member.user.name.substring(0, 1)
                              : '?',
                          style: const TextStyle(
                              color: corPrincipal,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(member.user.name),
                      subtitle: Text('Nível: ${member.skillLevel}',
                          style: TextStyle(color: Colors.grey[600])),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (member.role == MemberRole.owner)
                            const _RoleTag(
                                text: 'Dono',
                                color: corPrincipal,
                                icon: Icons.star),
                          if (member.role == MemberRole.admin)
                            const _RoleTag(
                                text: 'Admin',
                                color: corAdmin,
                                icon: Icons.shield_outlined),
                          if (canManageThisMember &&
                              member.user.uid != _currentUserId)
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert),
                              onSelected: (value) {
                                if (value == 'remove') {
                                  _removeMember(member.user.uid);
                                } else if (value == 'promote') {
                                  _promoteToAdmin(member.user.uid);
                                } else if (value == 'demote') {
                                  _demoteFromAdmin(member.user.uid);
                                } else if (value == 'transfer_owner') {
                                  _transferOwnership(member.user.uid);
                                }
                              },
                              itemBuilder: (BuildContext context) {
                                final items = <PopupMenuEntry<String>>[];
                                if (isCurrentUserOwner) {
                                  if (member.role == MemberRole.member) {
                                    items.add(const PopupMenuItem<String>(
                                        value: 'promote',
                                        child: Text('Promover a Admin')));
                                  } else if (member.role == MemberRole.admin) {
                                    items.add(const PopupMenuItem<String>(
                                        value: 'demote',
                                        child: Text('Rebaixar para Membro')));
                                  }
                                  items.add(const PopupMenuItem<String>(
                                      value: 'transfer_owner',
                                      child: Text('Transferir Dono')));
                                  items.add(const PopupMenuDivider());
                                  items.add(const PopupMenuItem<String>(
                                      value: 'remove',
                                      child: Text('Remover do Grupo',
                                          style:
                                              TextStyle(color: Colors.red))));
                                } else if (isCurrentUserAdmin &&
                                    member.role == MemberRole.member) {
                                  items.add(const PopupMenuItem<String>(
                                      value: 'promote',
                                      child: Text('Promover a Admin')));
                                  items.add(const PopupMenuDivider());
                                  items.add(const PopupMenuItem<String>(
                                      value: 'remove',
                                      child: Text('Remover do Grupo',
                                          style:
                                              TextStyle(color: Colors.red))));
                                }
                                return items;
                              },
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (!isCurrentUserOwner)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.exit_to_app),
                      label: const Text('Sair do Grupo'),
                      onPressed: _leaveGroup,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 12.0)),
                    ),
                  ),
                )
            ],
          );
        },
      ),
    );
  }
}

class _RoleTag extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;

  const _RoleTag({required this.text, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SkillLevelDialog extends StatefulWidget {
  final String memberName;
  final int initialSkill;

  const _SkillLevelDialog(
      {required this.memberName, required this.initialSkill});

  @override
  State<_SkillLevelDialog> createState() => _SkillLevelDialogState();
}

class _SkillLevelDialogState extends State<_SkillLevelDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _skillController;
  late double _currentSkill;

  @override
  void initState() {
    super.initState();
    _currentSkill = widget.initialSkill.clamp(1, 100).toDouble();
    _skillController =
        TextEditingController(text: _currentSkill.round().toString());
  }

  @override
  void dispose() {
    _skillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nível de ${widget.memberName}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Defina o nível de habilidade (1 a 100):'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _skillController,
              textAlign: TextAlign.center,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                _SkillLevelInputFormatter(),
              ],
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: corPrincipal,
              ),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Inválido';
                }
                final level = int.tryParse(value);
                if (level == null || level < 1 || level > 100) {
                  return 'Valor entre 1-100';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context)
                  .pop(int.tryParse(_skillController.text) ?? 1);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _SkillLevelInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue;
    }
    final int? value = int.tryParse(newValue.text);
    if (value == null) {
      return oldValue;
    }
    if (value > 100) {
      return oldValue;
    }
    return newValue;
  }
}