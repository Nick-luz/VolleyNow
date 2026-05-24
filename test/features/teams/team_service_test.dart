import 'package:app_volei/core/models/models.dart';
import 'package:app_volei/core/services/team_service.dart';
import 'package:flutter_test/flutter_test.dart';

// --- Listas de Jogadores Falsos para Testes ---

// 4 jogadores (Nível total: 300)
final fakePlayers4 = [
  EventAttendee(user: AppUser(uid: 'p1', name: 'Ana'), status: AttendeeStatus.confirmed, skillLevel: 90),
  EventAttendee(user: AppUser(uid: 'p2', name: 'Bruno'), status: AttendeeStatus.confirmed, skillLevel: 80),
  EventAttendee(user: AppUser(uid: 'p3', name: 'Carla'), status: AttendeeStatus.confirmed, skillLevel: 70),
  EventAttendee(user: AppUser(uid: 'p4', name: 'Daniel'), status: AttendeeStatus.confirmed, skillLevel: 60),
];

// 5 jogadores (Nível total: 350)
final fakePlayers5 = [
  ...fakePlayers4,
  EventAttendee(user: AppUser(uid: 'p5', name: 'Edu'), status: AttendeeStatus.confirmed, skillLevel: 50),
];

// Função helper para pegar o nível de um jogador pelo UID (para os testes de balanço)
int getSkill(String uid, List<EventAttendee> players) =>
    players.firstWhere((p) => p.user.uid == uid).skillLevel;

void main() {
  // 'group' agrupa testes relacionados
  group('TeamService Unit Tests', () {
    late TeamService teamService;

    // 'setUp' roda antes de cada teste
    setUp(() {
      teamService = TeamService();
    });

    // --- Testes de Casos Padrão ---

    test('generateTeamProposals (Aleatório) deve distribuir todos os jogadores', () {
      final proposals = teamService.generateTeamProposals(
        confirmedAttendees: fakePlayers4,
        drawMethod: 'Aleatório',
        playersPerTeamRule: 2,
      );
      final teams = proposals['proposal_1']?['teams'] as Map<String, dynamic>?;
      final allPlayersInTeams = teams?.values.expand((list) => list).length;
      
      expect(allPlayersInTeams, fakePlayers4.length);
      expect(teams!.length, 2);
    });

    test('generateTeamProposals (Balanceado Inteligente) deve criar 2 times', () {
      final proposals = teamService.generateTeamProposals(
        confirmedAttendees: fakePlayers4,
        drawMethod: 'Balanceado Inteligente',
        playersPerTeamRule: 2,
      );
      final teams = proposals['proposal_1']?['teams'] as Map<String, dynamic>?;
      expect(teams, isNotNull);
      expect(teams!.length, 2);
      expect(teams['Time 1']!.length, 2);
      expect(teams['Time 2']!.length, 2);
    });
    
    // --- Testes de Lógica de Balanceamento ---

    test('deve balancear os times por nível (Balanceado Sequencial)', () {
      // Jogadores: 90, 80, 70, 60
      // Lógica esperada:
      // Time 1: 90
      // Time 2: 80
      // Time 2 (80) + 70 = 150
      // Time 1 (90) + 60 = 150
      // Resultado: Time 1 [p1, p4] (150) vs Time 2 [p2, p3] (150)
      
      final proposals = teamService.generateTeamProposals(
        confirmedAttendees: fakePlayers4,
        drawMethod: 'Balanceado Sequencial',
        playersPerTeamRule: 2,
      );
      
      final teams = proposals['proposal_1']?['teams'] as Map<String, dynamic>;
      
      final team1Uids = List<String>.from(teams['Time 1']!);
      final team2Uids = List<String>.from(teams['Time 2']!);

      final team1Skill = team1Uids.fold<int>(0, (sum, uid) => sum + getSkill(uid, fakePlayers4));
      final team2Skill = team2Uids.fold<int>(0, (sum, uid) => sum + getSkill(uid, fakePlayers4));

      // Espera que a diferença de nível seja mínima (ex: 0 neste caso)
      expect((team1Skill - team2Skill).abs(), 0);
    });

    // --- Testes de Casos Extremos (Edge Cases) ---

    test('deve retornar um mapa de propostas vazio se não houver jogadores', () {
      final proposals = teamService.generateTeamProposals(
        confirmedAttendees: [], // Lista Vazia
        drawMethod: 'Aleatório',
        playersPerTeamRule: 2,
      );
      
      // A lógica de geração de propostas não deve rodar
      expect(proposals.isEmpty, isTrue);
    });

    test('deve lidar com 5 jogadores para 3 times (distribuição 2, 2, 1)', () {
      // Regra: 2 por time. Total: 5. (5 / 2).ceil() = 3 times.
      final proposals = teamService.generateTeamProposals(
        confirmedAttendees: fakePlayers5,
        drawMethod: 'Aleatório',
        playersPerTeamRule: 2, 
      );
      
      final teams = proposals['proposal_1']?['teams'] as Map<String, dynamic>?;
      
      expect(teams, isNotNull);
      expect(teams!.length, 3); // Deve criar 3 times
      
      // Converte os times para uma lista de contagem de jogadores
      final playerCounts = teams.values.map((list) => list.length).toList();
      playerCounts.sort((a, b) => b.compareTo(a)); // Ordena [2, 2, 1]
      
      expect(playerCounts, [2, 2, 1]);
    });
  });
}
