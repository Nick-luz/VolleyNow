import 'dart:convert';
// import 'dart:math' as math; // REMOVIDO - Não é mais necessário aqui
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/team_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';


class TeamsScreen extends StatefulWidget {
  final String eventId;
  final String groupName;

  const TeamsScreen({
    super.key,
    required this.eventId,
    required this.groupName,
  });

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen>
    with TickerProviderStateMixin {
  final EventService _eventService = EventService();
  final TeamService _teamService = TeamService();
  late Future<EventDetailsBundle> _detailsFuture;
  bool _isGenerating = false;

  Map<String, dynamic>? _originalProposals;
  Map<String, dynamic>? _currentProposals;
  bool _isDirty = false;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _loadDetails() {
    _originalProposals = null;
    _currentProposals = null;
    _isDirty = false;
    _detailsFuture =
        _eventService.getEventDetailsWithAttendees(widget.eventId);
  }

  void _initTeamsState(Map<String, dynamic> teamsData) {
    _originalProposals = jsonDecode(jsonEncode(teamsData));
    _currentProposals = jsonDecode(jsonEncode(teamsData));
  }

  void _initTabController(int length) {
    _tabController?.dispose();
    _tabController = TabController(length: length, vsync: this);
  }

  void _onPlayerMoved(
      String proposalKey, String playerId, String fromTeam, String toTeam) {
    if (fromTeam == toTeam) return;
    setState(() {
      final proposalTeams =
          _currentProposals![proposalKey]['teams'] as Map<String, dynamic>;
      (proposalTeams[fromTeam] as List).remove(playerId);
      (proposalTeams[toTeam] as List).add(playerId);
      _isDirty = true;
    });
  }

  void _onRevert() {
    setState(() {
      _currentProposals = jsonDecode(jsonEncode(_originalProposals));
      _isDirty = false;
    });
  }

  Future<void> _onSave() async {
    try {
      await _teamService.saveGeneratedTeams(
          widget.eventId, _currentProposals!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Times atualizados!'),
              backgroundColor: corConfirmado),
        );
      }
      setState(() {
        _originalProposals = jsonDecode(jsonEncode(_currentProposals));
        _isDirty = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Erro ao salvar: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- WIDGET DO BOTÃO FLUTUANTE (REFEITO) ---
  Widget _buildActionButtons() {
    // Retorna apenas a Row, sem o Container branco
    return Row(
      key: const ValueKey('action_buttons_container'),
      mainAxisSize: MainAxisSize.max, // Para encolher ao centro
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FloatingActionButton.extended(
          heroTag: 'revert_button',
          onPressed: _onRevert,
          label: const Text('Voltar'),
          icon: const Icon(Icons.undo),
          backgroundColor: Colors.white,
          foregroundColor: corPrincipal,
          elevation: 4.0,
        ),
        const SizedBox(width: 16),
        FloatingActionButton.extended(
          heroTag: 'save_button',
          onPressed: _onSave,
          label: const Text('Salvar'),
          icon: const Icon(Icons.save),
          backgroundColor: corPrincipal,
          foregroundColor: Colors.white,
          elevation: 4.0,
        ),
      ],
    );
  }
  // --- FIM DA ATUALIZAÇÃO ---

  Future<void> _generateTeams(EventDetailsBundle bundle) async {
    if (!mounted || _isGenerating) return;
    setState(() => _isGenerating = true);

    final confirmedAttendees = bundle.attendees
        .where((a) => a.status == AttendeeStatus.confirmed)
        .toList();
    if (confirmedAttendees.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não há jogadores confirmados para gerar os times.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      setState(() => _isGenerating = false);
      return;
    }

    final drawMethod = bundle.eventData['drawMethod'] as String? ?? 'Aleatório';
    final playersPerTeamRule =
        int.tryParse(bundle.eventData['playersPerTeam'] ?? '6') ?? 6;

    // --- GRANDE MUDANÇA AQUI ---
    // A lógica complexa foi substituída por uma única chamada ao serviço.
    final Map<String, dynamic> finalTeamProposals =
        _teamService.generateTeamProposals(
      confirmedAttendees: confirmedAttendees,
      drawMethod: drawMethod,
      playersPerTeamRule: playersPerTeamRule,
    );
    // --- FIM DA MUDANÇA ---

    try {
      await _teamService.saveGeneratedTeams(
          widget.eventId, finalTeamProposals);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Propostas de times geradas com sucesso!'),
            backgroundColor: corConfirmado,
          ),
        );
      }
      setState(() {
        _isGenerating = false;
        _initTeamsState(finalTeamProposals);
        _initTabController(finalTeamProposals.length);
        _isDirty = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao gerar times: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _loadDetails();
        });
      }
    }
  }

  // --- MÉTODOS DE LÓGICA DE GERAÇÃO FORAM REMOVIDOS DAQUI ---
  // _generateRandomTeams(...)
  // _generateBalancedBySumTeams(...)
  // _generateTieredRandomTeams(...)
  // _distributePlayersSequentially(...)
  // _convertTeamListToMap(...)

  @override
  Widget build(BuildContext buildContext) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Times do Evento',
            style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<EventDetailsBundle>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Erro ao carregar os times.'));
          }

          final bundle = snapshot.data!;
          final eventData = bundle.eventData;
          final attendees = bundle.attendees;

          final groupDoc = bundle.groupDoc;
          final groupData = groupDoc?.data() as Map<String, dynamic>? ?? {};
          final ownerId = groupData['ownerId'];
          final adminIds = List<String>.from(groupData['admins'] ?? []);
          final currentUserId = FirebaseAuth.instance.currentUser?.uid;

          final bool canManageTeams = (currentUserId != null &&
              (currentUserId == ownerId || adminIds.contains(currentUserId)));

          final proposalsData = eventData['teams'] as Map<String, dynamic>?;

          if (proposalsData != null && proposalsData.isNotEmpty) {
            if (_originalProposals == null) {
              _initTeamsState(proposalsData);
              _initTabController(proposalsData.length);
            }
          } else {
            final deadlineTimestamp =
                eventData['confirmationDeadline'] as Timestamp?;
            if (deadlineTimestamp != null) {
              final deadlineDate = deadlineTimestamp.toDate();
              if (DateTime.now().isAfter(deadlineDate) && !_isGenerating) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _generateTeams(bundle);
                });
              }
            }
          }

          if (_currentProposals == null) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  if (canManageTeams)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(_isGenerating ? null : Icons.shuffle),
                        label: _isGenerating
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text('Gerar Times'),
                        onPressed:
                            _isGenerating ? null : () => _generateTeams(bundle),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: corPrincipal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  const Expanded(
                    child: Center(
                      child: Text('Os times ainda não foram gerados.'),
                    ),
                  ),
                ],
              ),
            );
          }

          final proposals = _currentProposals!.entries.toList();
          proposals.sort((a, b) => a.key.compareTo(b.key));

          return Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
                    child: Column(
                      children: [
                        if (canManageTeams)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: Icon(_isGenerating ? null : Icons.shuffle),
                              label: _isGenerating
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2))
                                  : const Text('Gerar Novamente'),
                              onPressed:
                                  _isGenerating ? null : () => _generateTeams(bundle),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: corPrincipal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        if (canManageTeams) const SizedBox(height: 16),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 50,
                          color: Colors.grey[100],
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: TabBar(
                            controller: _tabController!,
                            indicator: const UnderlineTabIndicator(
                              borderSide:
                                  BorderSide(color: corPrincipal, width: 3.0),
                            ),
                            labelColor: corPrincipal,
                            unselectedLabelColor: Colors.grey,
                            tabs: proposals
                                .map((p) => Tab(text: p.value['label']))
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController!,
                            children: proposals.map((p) {
                              final proposalKey = p.key;
                              final proposalData = p.value as Map<String, dynamic>;
                              return _GeneratedTeamsCard(
                                key: ValueKey(proposalKey + _isDirty.toString()),
                                teamsData: proposalData['teams']
                                    as Map<String, dynamic>,
                                attendees: attendees,
                                canManageTeams: canManageTeams,
                                onPlayerMoved: (playerId, fromTeam, toTeam) {
                                  _onPlayerMoved(
                                      proposalKey, playerId, fromTeam, toTeam);
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              // --- ANIMAÇÃO ATUALIZADA ---
              AnimatedPositioned(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                bottom: _isDirty ? 16.0 : -50.0, // Começa fora da tela
                left: 16.0,
                right: 16.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: _isDirty ? 1.0 : 0.0,

                  child: _buildActionButtons(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GeneratedTeamsCard extends StatelessWidget {
  final Map<String, dynamic> teamsData;
  final List<EventAttendee> attendees;
  final bool canManageTeams;
  final Function(String playerId, String fromTeam, String toTeam) onPlayerMoved;

  const _GeneratedTeamsCard({
    super.key,
    required this.teamsData,
    required this.attendees,
    required this.canManageTeams,
    required this.onPlayerMoved,
  });

  String _getPlayerName(String uid) {
    try {
      return attendees.firstWhere((a) => a.user.uid == uid).user.name;
    } catch (e) {
      return 'Jogador não encontrado';
    }
  }

  int _getPlayerSkill(String uid) {
    try {
      return attendees.firstWhere((a) => a.user.uid == uid).skillLevel;
    } catch (e) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sortedTeams = teamsData.keys.toList()..sort();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 100.0),
        itemCount: sortedTeams.length,
        separatorBuilder: (context, index) => const Divider(height: 32),
        itemBuilder: (context, index) {
          final teamName = sortedTeams[index];
          final List<String> playerUids =
              List<String>.from(teamsData[teamName] ?? []);

          return DragTarget<Map<String, String>>(
            builder: (context, candidateData, rejectedData) {
              return Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: candidateData.isNotEmpty
                        ? corPrincipal
                        : Colors.transparent,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(teamName,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: corPrincipal)),
                    const SizedBox(height: 12),
                    ...playerUids.map((uid) {
                      final playerName = _getPlayerName(uid);
                      final playerSkill = _getPlayerSkill(uid);

                      final playerContent = Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: corPrincipal.withOpacity(0.1),
                            child: Text(
                              playerName.isNotEmpty
                                  ? playerName.substring(0, 1)
                                  : '?',
                              style: const TextStyle(
                                  color: corPrincipal,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  playerName,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text('Nível: $playerSkill',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600])),
                              ],
                            ),
                          ),
                        ],
                      );
                      
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            if (canManageTeams)
                              LongPressDraggable<Map<String, String>>(
                                data: {'playerId': uid, 'fromTeam': teamName},
                                delay: const Duration(milliseconds: 200),
                                feedback: Material(
                                  elevation: 4.0,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    width: 250, 
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                                    child: playerContent,
                                  ),
                                ),
                                childWhenDragging: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Icon(Icons.drag_handle, color: Colors.grey[200]),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Icon(Icons.drag_handle, color: Colors.grey[400]),
                                ),
                              )
                            else
                              const SizedBox(width: 48), 
                            
                            Expanded(child: playerContent),
                          ],
                        ),
                      );
                    }).toList(),
                    if (playerUids.isEmpty)
                      const Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text('Arraste um jogador para este time',
                            style: TextStyle(color: Colors.grey)),
                      )
                  ],
                ),
              );
            },
            onWillAccept: (data) => true,
            onAccept: (data) {
              onPlayerMoved(data['playerId']!, data['fromTeam']!, teamName);
            },
          );
        },
      ),
    );
  }
}