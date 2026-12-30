import '../models/game_mode.dart';

class ChallengeScenario {
  final String id;
  final String titulo;
  final String subtitulo;
  final String objetivo;
  final GameMode mode;
  final String associacaoId;
  final String divisaoId;
  final int jornadasRestantes;

  const ChallengeScenario({
    required this.id,
    required this.titulo,
    required this.subtitulo,
    required this.objetivo,
    required this.mode,
    required this.associacaoId,
    required this.divisaoId,
    required this.jornadasRestantes,
  });
}

class ChallengesData {
  static const List<ChallengeScenario> scenarios = [
    ChallengeScenario(
      id: 'missao_salvacao',
      titulo: 'Operação Salvação',
      subtitulo: '6 jornadas finais • Último lugar • Saldo apertado',
      objetivo: 'Tira o clube da zona de descida (evitar últimos 2 lugares).',
      mode: GameMode.treinador,
      associacaoId: 'af_porto',
      divisaoId: 'af_porto_ligapro',
      jornadasRestantes: 6,
    ),
    ChallengeScenario(
      id: 'missao_taca_zero',
      titulo: 'Taça sem Orçamento',
      subtitulo: 'Meias-Finais da Taça Distrital • Cofre a €150',
      objetivo: 'Conquista a Taça Distrital sem dinheiro para reforços.',
      mode: GameMode.treinador,
      associacaoId: 'af_braga',
      divisaoId: 'af_braga_pronacional',
      jornadasRestantes: 5,
    ),
    ChallengeScenario(
      id: 'missao_matador',
      titulo: 'Explosão de Craque',
      subtitulo: '5 jornadas finais • Modo Jogador • Olheiros na bancada',
      objetivo: 'Marca 5+ golos nas últimas 5 jornadas para saltar de divisão.',
      mode: GameMode.jogador,
      associacaoId: 'af_porto',
      divisaoId: 'af_porto_ligapro',
      jornadasRestantes: 5,
    ),
    ChallengeScenario(
      id: 'missao_sprint_titulo',
      titulo: 'Sprint pelo Título',
      subtitulo: '5 jornadas finais • A 3 pontos do líder',
      objetivo: 'Termina em 1.º lugar e sobe ao Campeonato de Portugal.',
      mode: GameMode.treinador,
      associacaoId: 'af_porto',
      divisaoId: 'af_porto_ligapro',
      jornadasRestantes: 5,
    ),
  ];

  static ChallengeScenario byId(String id) => scenarios.firstWhere(
        (s) => s.id == id,
        orElse: () => scenarios.first,
      );
}
