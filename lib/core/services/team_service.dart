import 'dart:math' as math;
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TeamService {
  // REMOVEMOS a instância do Firebase daqui.
  // O construtor 'TeamService()' agora é "limpo" e não falhará no teste.

  Future<void> saveGeneratedTeams(
      String eventId, Map<String, dynamic> teams) async {
    // ADICIONAMOS a instância do Firebase AQUI,
    // dentro do único método que realmente a utiliza.
    // Isso funciona no app, pois o Firebase.initializeApp() já foi chamado no main.dart
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;

    final eventRef = _firestore.collection('events').doc(eventId);
    await eventRef.update({'teams': teams});
  }

  // --- LÓGICA MOVIDA DA TELA PARA O SERVIÇO ---
  // Esta função é lógica pura e não depende do Firebase.
  // É ela que queremos testar.

  Map<String, dynamic> generateTeamProposals({
    required List<EventAttendee> confirmedAttendees,
    required String drawMethod,
    required int playersPerTeamRule,
  }) {
    final int totalPlayers = confirmedAttendees.length;
    final Map<String, dynamic> finalTeamProposals = {};

    if (totalPlayers == 0) {
      return finalTeamProposals; // Retorna {}
    }

    int qtyProposal1;
    if (totalPlayers < (playersPerTeamRule * 2)) {
      qtyProposal1 = 2;
    } else {
      qtyProposal1 = (totalPlayers / playersPerTeamRule).ceil();
    }
    if (totalPlayers < 2) {
      qtyProposal1 = 1;
    }

    Map<String, List<String>> getTeamsForProposal(int teamQty) {
      switch (drawMethod) {
        case 'Balanceado Sequencial':
          return _generateBalancedBySumTeams(confirmedAttendees, teamQty);
        case 'Balanceado Inteligente':
          return _generateTieredRandomTeams(confirmedAttendees, teamQty);
        case 'Aleatório':
        default:
          return _generateRandomTeams(confirmedAttendees, teamQty);
      }
    }

    final teamsProposal1 = getTeamsForProposal(qtyProposal1);
    finalTeamProposals['proposal_1'] = {
      'label': 'Opção 1',
      'teams': teamsProposal1,
    };

    const List<int> commonSizes = [4, 5, 6, 7];
    final List<int> validSizes = commonSizes.where((size) {
      return (totalPlayers ~/ size) >= 2;
    }).toList();

    int? bestSize;
    if (validSizes.isNotEmpty) {
      validSizes.sort((a, b) {
        final remainderA = totalPlayers % a;
        final remainderB = totalPlayers % b;
        if (remainderA != remainderB) return remainderA.compareTo(remainderB);
        return a.compareTo(b);
      });
      bestSize = validSizes.first;
    }

    int qtyProposal2;
    if (bestSize != null) {
      qtyProposal2 = (totalPlayers / bestSize).ceil();
    } else {
      qtyProposal2 = 2;
    }

    if (qtyProposal2 == qtyProposal1) {
      int alternativeQty = qtyProposal1 + 1;
      if (totalPlayers / alternativeQty >= 2) {
        qtyProposal2 = alternativeQty;
      } else {
        alternativeQty = qtyProposal1 - 1;
        if (alternativeQty >= 2 && totalPlayers / alternativeQty >= 2) {
          qtyProposal2 = alternativeQty;
        }
      }
    }

    if (qtyProposal2 != qtyProposal1 && totalPlayers / qtyProposal2 >= 2) {
      final teamsProposal2 = getTeamsForProposal(qtyProposal2);

      finalTeamProposals['proposal_2'] = {
        'label': 'Opção 2',
        'teams': teamsProposal2,
      };
    }

    return finalTeamProposals;
  }

  Map<String, List<String>> _generateRandomTeams(
      List<EventAttendee> players, int teamQuantity) {
    List<EventAttendee> shuffledPlayers = List.from(players);
    shuffledPlayers.shuffle();
    return _distributePlayersSequentially(shuffledPlayers, teamQuantity);
  }

  Map<String, List<String>> _generateBalancedBySumTeams(
      List<EventAttendee> players, int teamQuantity) {
    List<EventAttendee> sortedPlayers = List.from(players);
    final random = math.Random();
    sortedPlayers.sort((a, b) {
      final skillCompare = b.skillLevel.compareTo(a.skillLevel);
      if (skillCompare != 0) return skillCompare;
      return random.nextBool() ? 1 : -1;
    });

    List<List<EventAttendee>> teamsList =
        List.generate(teamQuantity, (_) => []);
    List<int> teamSkillTotals = List.generate(teamQuantity, (_) => 0);

    for (final player in sortedPlayers) {
      int lowestSkillTeamIndex = 0;
      for (int i = 1; i < teamQuantity; i++) {
        if (teamSkillTotals[i] < teamSkillTotals[lowestSkillTeamIndex]) {
          lowestSkillTeamIndex = i;
        }
      }
      teamsList[lowestSkillTeamIndex].add(player);
      teamSkillTotals[lowestSkillTeamIndex] += player.skillLevel;
    }

    teamsList.sort((a, b) => b.length.compareTo(a.length));

    return _convertTeamListToMap(teamsList);
  }

  Map<String, List<String>> _generateTieredRandomTeams(
      List<EventAttendee> players, int teamQuantity) {
    List<EventAttendee> sortedPlayers = List.from(players);
    final random = math.Random();
    sortedPlayers.sort((a, b) {
      final skillCompare = b.skillLevel.compareTo(a.skillLevel);
      if (skillCompare != 0) return skillCompare;
      return random.nextBool() ? 1 : -1;
    });

    List<List<EventAttendee>> tiers = [];
    for (int i = 0; i < sortedPlayers.length; i += teamQuantity) {
      tiers.add(sortedPlayers.sublist(
          i, math.min(i + teamQuantity, sortedPlayers.length)));
    }

    for (var tier in tiers) {
      tier.shuffle();
    }

    List<EventAttendee> finalPlayerList = tiers.expand((tier) => tier).toList();

    return _distributePlayersSequentially(finalPlayerList, teamQuantity);
  }

  Map<String, List<String>> _distributePlayersSequentially(
      List<EventAttendee> players, int teamCount) {
    final Map<String, List<String>> teams = {};
    for (int i = 0; i < players.length; i++) {
      final teamNumber = (i % teamCount) + 1;
      final teamKey = 'Time $teamNumber';
      if (teams[teamKey] == null) {
        teams[teamKey] = [];
      }
      teams[teamKey]!.add(players[i].user.uid);
    }
    return teams;
  }

  Map<String, List<String>> _convertTeamListToMap(
      List<List<EventAttendee>> teamsList) {
    final Map<String, List<String>> finalTeams = {};
    for (int i = 0; i < teamsList.length; i++) {
      final teamKey = 'Time ${i + 1}';
      finalTeams[teamKey] =
          teamsList[i].map((attendee) => attendee.user.uid).toList();
    }
    return finalTeams;
  }
}