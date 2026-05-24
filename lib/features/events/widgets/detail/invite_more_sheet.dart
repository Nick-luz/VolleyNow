import 'package:app_volei/core/models/models.dart';
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class InviteMoreSheet extends StatefulWidget {
  final String groupId;
  final String eventId;
  final List<String> currentInvitedIds;
  final GroupService groupService;
  final EventService eventService;

  const InviteMoreSheet({
    super.key,
    required this.groupId,
    required this.eventId,
    required this.currentInvitedIds,
    required this.groupService,
    required this.eventService,
  });

  @override
  State<InviteMoreSheet> createState() => _InviteMoreSheetState();
}

class _InviteMoreSheetState extends State<InviteMoreSheet> {
  List<AppUser> _membersToInvite = [];
  final List<String> _selectedMemberIds = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    final allMembers = await widget.groupService.getGroupMembers(widget.groupId);
    if (mounted) {
      setState(() {
        _membersToInvite = allMembers
            .where((member) => !widget.currentInvitedIds.contains(member.uid))
            .toList();
        _isLoading = false;
      });
    }
  }

  Future<void> _inviteSelectedMembers() async {
    if (_selectedMemberIds.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.eventService
          .addMembersToEvent(widget.eventId, _selectedMemberIds);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Membros convidados com sucesso!"),
          backgroundColor: Colors.green,
        ));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Erro ao convidar: $e"),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text("Convidar Mais Membros",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _membersToInvite.isEmpty
                      ? const Center(
                          child: Text(
                              "Todos os membros do grupo já foram convidados."))
                      : ListView.builder(
                          itemCount: _membersToInvite.length,
                          itemBuilder: (context, index) {
                            final member = _membersToInvite[index];
                            return CheckboxListTile(
                              title: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor:
                                        corPrincipal.withOpacity(0.1),
                                    child: Text(
                                      member.name.isNotEmpty
                                          ? member.name.substring(0, 1)
                                          : '?',
                                      style: const TextStyle(
                                          color: corPrincipal,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      member.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              value: _selectedMemberIds.contains(member.uid),
                              onChanged: (bool? value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedMemberIds.add(member.uid);
                                  } else {
                                    _selectedMemberIds.remove(member.uid);
                                  }
                                });
                              },
                            );
                          },
                        ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_selectedMemberIds.isEmpty || _isSaving)
                    ? null
                    : _inviteSelectedMembers,
                style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    foregroundColor: Colors.white),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text("Convidar Selecionados"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}