import 'dart:math';
import '../data/achievements_data.dart';
import '../data/challenges_data.dart';
import '../data/distrital_data.dart';
import '../data/national_leagues_data.dart';
import '../data/portugal_afs_data.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/dilemma_event.dart';
import '../models/football_association.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/player.dart';
import '../models/sponsor.dart';
import '../models/team.dart';
import 'dilemma_engine.dart';

class MatchSummaryResult {
  final CareerState nextState;
  final int receitasTotais;
  final List<String> detalhesFinanceiros;
  final int deltaDirecao;
  final int deltaBalneario;
  final int deltaAdeptos;
  final String? lesaoNoticia;
  final String? suspensaoNoticia;
  final String? bonusPatrocinador;

  const MatchSummaryResult({
    required this.nextState,
    required this.receitasTotais,
    this.detalhesFinanceiros = const [],
    required this.deltaDirecao,
    required this.deltaBalneario,
    required this.deltaAdeptos,
    this.lesaoNoticia,
    this.suspensaoNoticia,
    this.bonusPatrocinador,
  });
}

class SeasonGalaAwards {
  final String jogadorDoAno;
  final String jogadorDoAnoDetalhe;
  final String treinadorDoAno;
  final String treinadorDoAnoDetalhe;
  final String botaDeOuro;
  final String botaDeOuroDetalhe;
  final List<String> onzeIdeal;

  const SeasonGalaAwards({
    required this.jogadorDoAno,
    required this.jogadorDoAnoDetalhe,
    required this.treinadorDoAno,
    required this.treinadorDoAnoDetalhe,
    required this.botaDeOuro,
    required this.botaDeOuroDetalhe,
    required this.onzeIdeal,
  });
}

class GameEngine {
  final Random _rng;

  GameEngine({Random? rng}) : _rng = rng ?? Random();

  /// Jornada limite de inscrições = 31 de Janeiro (~60% da época)
  static int registrationDeadlineRound(CareerState state) =>
      (state.totalJornadas * 0.60).round().clamp(6, state.totalJornadas - 2);

  /// A partir de 31 de Janeiro já não é permitido inscrever novos jogadores
  static bool isRegistrationWindowOpen(CareerState state) =>
      state.jornadaAtual <= registrationDeadlineRound(state);

  /// Mês aproximado da época (Setembro -> Maio, com 31 de Janeiro no fecho de inscrições)
  static String currentSeasonMonth(CareerState state) {
    final deadline = registrationDeadlineRound(state);
    if (state.jornadaAtual <= deadline) {
      final ratio = state.jornadaAtual / deadline;
      if (ratio <= 0.20) return 'Setembro';
      if (ratio <= 0.40) return 'Outubro';
      if (ratio <= 0.60) return 'Novembro';
      if (ratio <= 0.80) return 'Dezembro';
      return 'Janeiro';
    }
    final remaining = (state.totalJornadas - deadline).clamp(1, 30);
    final afterRatio = (state.jornadaAtual - deadline) / remaining;
    if (afterRatio <= 0.25) return 'Fevereiro';
    if (afterRatio <= 0.50) return 'Março';
    if (afterRatio <= 0.75) return 'Abril';
    return 'Maio';
  }

  /// Custos fixos progressivos por jornada (Modo Treinador):
  /// manutenção de campo/relvado, sede/bar, academia e deslocações/arbitragem.
  static ({int relvado, int estruturas, int operacao, int total})
      clubFixedCostsPerRound(CareerState state) {
    final relvado = state.nivelRelvado == 1
        ? 35
        : (state.nivelRelvado == 2 ? 75 : 135);
    final estruturas =
        (state.nivelBar - 1) * 35 +
            (state.nivelAcademia - 1) * 45 +
            (state.nivelBancada - 1) * 25 +
            (state.staffContratado != null ? 30 : 0);
    final baseOp =
        NationalLeaguesData.isNationalDivision(state.divisaoId) ? 140 : 45;
    final epocaEscala = (state.epoca - 1).clamp(0, 5) * 15;
    final operacao = baseOp + epocaEscala;
    return (
      relvado: relvado,
      estruturas: estruturas,
      operacao: operacao,
      total: relvado + estruturas + operacao,
    );
  }

  /// Custos de vida mensais reais (Modo Jogador, a cada 4 jornadas)
  /// escalados com bens pessoais e rendimento salarial.
  static ({int renda, int transporte, int impostos, int total})
      playerMonthlyExpenses(CareerState state) {
    final ownsApt = state.bensPessoais.contains('apartamento');
    final ownsCar = state.bensPessoais.contains('carro');
    final renda = ownsApt ? 70 : 180;
    final transporte = ownsCar ? 95 : 45;
    final salario = state.userPlayer?.salarioJogo ?? 220;
    final impostos = 25 +
        (state.bensPessoais.contains('relogio') ? 25 : 0) +
        (state.bensPessoais.contains('cafe_vila') ? 45 : 0) +
        (salario * 0.08).round();
    return (
      renda: renda,
      transporte: transporte,
      impostos: impostos,
      total: renda + transporte + impostos,
    );
  }

  static String _sanitizeName(String raw, String fallback) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\x00-\x1F\x7F<>]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return fallback;
    return cleaned.length > 28 ? cleaned.substring(0, 28) : cleaned;
  }

  CareerState createNewCareer({
    required GameMode mode,
    required String name,
    required String associacaoId,
    required String divisaoId,
    String? serieId,
    required String selectedTeamId,
    PlayerPosition? playerPosition,
    String? existingPlayerId,
    int? previewSeed,
    int? customRemate,
    int? customPasse,
    int? customVelocidade,
    int? customDefesa,
  }) {
    final safeName = _sanitizeName(
      name,
      mode == GameMode.treinador ? 'Mister Distrital' : 'Craque da Vila',
    );
    final af = PortugalAfsData.findAssociation(associacaoId);
    final division = PortugalAfsData.findDivision(af, divisaoId);
    final series = division.findSeries(serieId);
    final teams = DistritalData.createTeamsFromSeries(
      series,
      seed: previewSeed ?? (DateTime.now().millisecondsSinceEpoch % 100000),
    );

    String? userPlayerId;
    final updatedTeams = teams.map((team) {
      if (team.id != selectedTeamId) return team;

      if (mode == GameMode.jogador) {
        if (existingPlayerId != null) {
          userPlayerId = existingPlayerId;
          final updatedSquad = team.plantel.map((p) {
            if (p.id == existingPlayerId) {
              return p.copyWith(isUser: true, titular: true);
            }
            return p;
          }).toList();
          return team.copyWith(plantel: updatedSquad);
        } else {
          final pos = playerPosition ?? PlayerPosition.ava;
          userPlayerId = 'user_custom_player';
          final customPlayer = Player(
            id: userPlayerId!,
            nome: safeName,
            posicao: pos,
            idade: 19,
            remate: customRemate ?? (pos == PlayerPosition.ava ? 65 : 54),
            passe: customPasse ?? (pos == PlayerPosition.med ? 66 : 56),
            velocidade: customVelocidade ?? 64,
            defesa: customDefesa ??
                ((pos == PlayerPosition.def || pos == PlayerPosition.gr) ? 65 : 46),
            energia: 96,
            moral: 75,
            salarioJogo: 220,
            titular: true,
            isUser: true,
          );
          final squad = List<Player>.from(team.plantel);
          final replaceIdx = squad.indexWhere((p) => p.posicao == pos && p.titular);
          if (replaceIdx != -1) {
            squad[replaceIdx] = customPlayer;
          } else {
            squad.insert(0, customPlayer);
          }
          return team.copyWith(plantel: squad);
        }
      }
      return team;
    }).toList();

    final fixtures = _generateDoubleRoundRobin(updatedTeams.map((t) => t.id).toList());
    final firstDilemma = _pickInitialDilemma(mode);
    final cupOpponent = updatedTeams.firstWhere(
      (t) => t.id != selectedTeamId,
      orElse: () => updatedTeams.first,
    );

    // Definir rival direto (clube mais próximo em força) e capitão inicial
    final userTeamObj = updatedTeams.firstWhere((t) => t.id == selectedTeamId);
    final otherClubs =
        updatedTeams.where((t) => t.id != selectedTeamId).toList()
          ..sort((a, b) => (a.forcaBase - userTeamObj.forcaBase)
              .abs()
              .compareTo((b.forcaBase - userTeamObj.forcaBase).abs()));
    final rivalId = otherClubs.isNotEmpty ? otherClubs.first.id : null;
    final initialCaptain = userTeamObj.plantel.isNotEmpty
        ? (List<Player>.from(userTeamObj.plantel)
              ..sort((a, b) => (b.overall + b.idade).compareTo(a.overall + a.idade)))
            .first
            .id
        : null;

    return CareerState(
      mode: mode,
      managerOrPlayerName: safeName,
      userTeamId: selectedTeamId,
      userPlayerId: userPlayerId,
      associacaoId: af.id,
      associacaoNome: af.nome,
      divisaoId: division.id,
      divisao: division.nome,
      serieId: series.id,
      serieNome: series.nome,
      epoca: 1,
      jornadaAtual: 1,
      dinheiro: mode == GameMode.treinador ? 1800 : 350,
      relacaoDirecao: 62,
      relacaoBalneario: 65,
      relacaoAdeptos: 58,
      energiaPessoal: 95,
      moralGeral: 70,
      capitaoId: initialCaptain,
      rivalId: rivalId,
      dilemaAtualId: firstDilemma.id,
      patrocinador: DistritalData.patrocinadores.first,
      equipas: updatedTeams,
      calendario: fixtures,
      tacaDistrital: CupRoundState(
        faseIndex: 0,
        opponentTeamId: cupOpponent.id,
        opponentTeamName: cupOpponent.nome,
        opponentStrength: cupOpponent.forcaBase,
        isHome: _rng.nextBool(),
        eliminatoriaPendente: false,
      ),
      historico: [
        CareerLogEntry(
          jornada: 1,
          titulo: mode == GameMode.treinador
              ? 'Apresentação no clube'
              : 'Assinatura de contrato',
          detalhe: mode == GameMode.treinador
              ? '$safeName assumiu o comando técnico na ${af.nome} (${division.nome}).'
              : '$safeName juntou-se ao plantel na ${af.nome} (${division.nome}).',
        ),
      ],
    );
  }

  List<Fixture> _generateDoubleRoundRobin(List<String> teamIds) {
    final ids = List<String>.from(teamIds)..shuffle(_rng);
    const byeId = '__BYE__';
    if (ids.length.isOdd) {
      ids.add(byeId);
    }
    final n = ids.length;
    final half = n ~/ 2;
    final firstHalf = <Fixture>[];

    final rotating = List<String>.from(ids);
    for (int round = 0; round < n - 1; round++) {
      final jornada = round + 1;
      for (int i = 0; i < half; i++) {
        final t1 = rotating[i];
        final t2 = rotating[n - 1 - i];
        if (t1 == byeId || t2 == byeId) continue;
        final swap = (round + i) % 2 == 1;
        firstHalf.add(Fixture(
          jornada: jornada,
          homeTeamId: swap ? t2 : t1,
          awayTeamId: swap ? t1 : t2,
        ));
      }
      final last = rotating.removeLast();
      rotating.insert(1, last);
    }

    final secondHalf = firstHalf.map((f) {
      return Fixture(
        jornada: f.jornada + (n - 1),
        homeTeamId: f.awayTeamId,
        awayTeamId: f.homeTeamId,
      );
    }).toList();

    return [...firstHalf, ...secondHalf];
  }

  DilemmaEvent _pickInitialDilemma(GameMode mode) {
    final eligible = DistritalData.todosDilemas.where((d) {
      if (d.isFollowUpOnly || d.trigger != null) return false;
      return d.onlyMode == null || d.onlyMode == mode;
    }).toList();
    return eligible[_rng.nextInt(eligible.length)];
  }

  (CareerState, String) applyTraining(
    CareerState state,
    TrainingIntensity intensity,
  ) {
    if (state.treinoFeitoEstaSemana) {
      return (state, 'Já realizaste o treino desta semana.');
    }

    int deltaEnergia;
    int deltaMoral;
    int statGain;
    double injuryChance;

    switch (intensity) {
      case TrainingIntensity.ligeiro:
        deltaEnergia = 18;
        deltaMoral = 3;
        statGain = 0;
        injuryChance = 0.01;
        break;
      case TrainingIntensity.equilibrado:
        deltaEnergia = -8;
        deltaMoral = 2;
        statGain = 1;
        injuryChance = 0.05;
        break;
      case TrainingIntensity.intenso:
        deltaEnergia = -18;
        deltaMoral = -2;
        statGain = 2;
        injuryChance = 0.22;
        break;
    }

    String? injuredName;
    final updatedTeams = state.equipas.map((team) {
      if (team.id != state.userTeamId) return team;

      final updatedSquad = team.plantel.map((p) {
        if (p.estaLesionado) return p;

        // No modo jogador, foco no próprio jogador + leve efeito nos colegas
        final isFocus = state.mode == GameMode.treinador || p.id == state.userPlayerId;
        final gain = isFocus ? statGain : 0;

        int newInjury = p.lesaoJornadas;
        if (injuredName == null &&
            isFocus &&
            _rng.nextDouble() < injuryChance &&
            (p.energia + deltaEnergia < 75 || intensity == TrainingIntensity.intenso)) {
          newInjury = 1 + _rng.nextInt(2);
          injuredName = p.nome;
        }

        return p.copyWith(
          remate: p.remate + (gain > 0 && _rng.nextBool() ? gain : 0),
          passe: p.passe + (gain > 0 && _rng.nextBool() ? gain : 0),
          velocidade: p.velocidade + (gain > 0 && _rng.nextBool() ? gain : 0),
          defesa: p.defesa + (gain > 0 && _rng.nextBool() ? gain : 0),
          energia: p.energia + deltaEnergia,
          moral: p.moral + deltaMoral,
          lesaoJornadas: newInjury,
        );
      }).toList();

      return team.copyWith(plantel: updatedSquad);
    }).toList();

    final bonus = intensity == TrainingIntensity.intenso
        ? 3
        : (intensity == TrainingIntensity.equilibrado ? 1 : 0);

    final summary = injuredName != null
        ? 'Treino ${intensity.label} concluído, mas $injuredName sofreu uma lesão muscular!'
        : 'Treino ${intensity.label} concluído com sucesso!';

    final newState = state.copyWith(
      treinoFeitoEstaSemana: true,
      energiaPessoal: state.energiaPessoal + deltaEnergia,
      moralGeral: state.moralGeral + deltaMoral,
      bonusProximoJogo: state.bonusProximoJogo + bonus,
      equipas: updatedTeams,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Treino ${intensity.label}',
          detalhe: summary,
        ),
        ...state.historico.take(119),
      ],
    );

    return (newState, summary);
  }

  (CareerState, String) applyDilemmaOption(
    CareerState state,
    DilemmaEvent event,
    DilemmaOption option,
  ) {
    final allOptionsCostMoney = event.opcoes.every((o) => o.deltaDinheiro < 0);
    if (!event.isFollowUpOnly &&
        !allOptionsCostMoney &&
        option.deltaDinheiro < 0 &&
        state.dinheiro < -option.deltaDinheiro) {
      return (
        state,
        'Saldo insuficiente (€${-option.deltaDinheiro}) para esta opção. Escolhe outra alternativa ou recorre ao Banco Local.'
      );
    }

    String? injuredName;
    final updatedTeams = state.equipas.map((team) {
      if (team.id != state.userTeamId) return team;
      final updatedSquad = team.plantel.map((p) {
        int newInjury = p.lesaoJornadas;
        if (injuredName == null &&
            p.titular &&
            !p.estaLesionado &&
            option.riscoLesao > 0 &&
            _rng.nextDouble() < option.riscoLesao) {
          newInjury = 1;
          injuredName = p.nome;
        }
        return p.copyWith(
          energia: p.energia + option.deltaEnergia,
          moral: p.moral + option.deltaMoral,
          lesaoJornadas: newInjury,
        );
      }).toList();
      return team.copyWith(plantel: updatedSquad);
    }).toList();

    final resolvedTitle = DilemmaEngine.resolveText(event.titulo, state);
    final resolvedOptionText = DilemmaEngine.resolveText(option.texto, state);
    final resolvedConsequence =
        DilemmaEngine.resolveText(option.consequenciaTexto, state);
    final msg = injuredName != null
        ? '$resolvedConsequence (Aviso: $injuredName lesionou-se!)'
        : resolvedConsequence;

    final nextEffects = List<String>.from(state.efeitosAtivos);
    if (option.ativarEfeito != null &&
        !nextEffects.contains(option.ativarEfeito)) {
      nextEffects.add(option.ativarEfeito!);
    }

    final nextSkills = List<String>.from(state.habilidadesJogador);
    if (option.desbloquearHabilidade != null &&
        !nextSkills.contains(option.desbloquearHabilidade)) {
      nextSkills.add(option.desbloquearHabilidade!);
    }

    final nextRecentes = Map<String, int>.from(state.dilemasRecentes);
    nextRecentes[event.id] = state.epoca;

    final nextState = state.copyWith(
      dilemaResolvidoEstaSemana: true,
      dinheiro: state.dinheiro + option.deltaDinheiro,
      relacaoDirecao: state.relacaoDirecao + option.deltaDirecao,
      relacaoBalneario: state.relacaoBalneario + option.deltaBalneario,
      relacaoAdeptos: state.relacaoAdeptos + option.deltaAdeptos,
      energiaPessoal: state.energiaPessoal + option.deltaEnergia,
      moralGeral: state.moralGeral + option.deltaMoral,
      bonusProximoJogo: state.bonusProximoJogo + option.bonusProximoJogo,
      reputacao: state.reputacao + option.deltaReputacao,
      relacaoVidaPessoal: state.relacaoVidaPessoal + option.deltaVidaPessoal,
      nivelDisciplina: state.nivelDisciplina + option.deltaDisciplina,
      nivelLealdade: state.nivelLealdade + option.deltaLealdade,
      efeitosAtivos: nextEffects,
      habilidadesJogador: nextSkills,
      dilemasRecentes: nextRecentes,
      eventoAgendadoId: option.agendarEventoId ?? state.eventoAgendadoId,
      eventoAgendadoJornada: option.agendarEventoId != null
          ? state.jornadaAtual + option.agendarEmJornadas
          : state.eventoAgendadoJornada,
      equipas: updatedTeams,
      manchetes: (option.ativarEfeito != null ||
              option.desbloquearHabilidade != null)
          ? ['$resolvedTitle: $resolvedOptionText', ...state.manchetes.take(7)]
          : state.manchetes,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: resolvedTitle,
          detalhe: '$resolvedOptionText — $msg',
        ),
        ...state.historico.take(119),
      ],
    );

    return (nextState, msg);
  }

  /// Espiar o próximo adversário (Modo Treinador): gera relatório real + recomendação tática +3 força
  (CareerState, String) scoutNextOpponent(CareerState state) {
    if (state.espiouEstaSemana) {
      return (state, 'Já espiaste o próximo adversário esta semana.');
    }
    final fixture = state.proximoJogoUsuario;
    if (fixture == null) {
      return (state, 'Não há jogo marcado nesta jornada.');
    }
    const cost = 90;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para enviar olheiro.');
    }

    final oppId = fixture.homeTeamId == state.userTeamId
        ? fixture.awayTeamId
        : fixture.homeTeamId;
    final opp = state.teamById(oppId);
    final home = state.teamById(fixture.homeTeamId);

    final attackers = opp.plantel
        .where((p) => p.posicao == PlayerPosition.ava)
        .toList();
    final defenders = opp.plantel
        .where((p) => p.posicao == PlayerPosition.def)
        .toList();
    final avgAtt = attackers.isEmpty
        ? opp.forcaBase
        : attackers.fold<int>(0, (s, p) => s + p.overall) ~/ attackers.length;
    final avgDef = defenders.isEmpty
        ? opp.forcaBase
        : defenders.fold<int>(0, (s, p) => s + p.overall) ~/ defenders.length;
    final star = opp.plantel.isNotEmpty
        ? (List<Player>.from(opp.plantel)
              ..sort((a, b) => b.overall.compareTo(a.overall)))
            .first
        : null;

    String recommendation;
    if (avgAtt > avgDef + 2) {
      recommendation =
          'Ataque forte ($avgAtt) vs defesa vulnerável ($avgDef). Recomendado: Bloco Baixo ou contra-ataque rápido.';
    } else if (avgDef > avgAtt + 2) {
      recommendation =
          'Defesa sólida ($avgDef), ataque modesto ($avgAtt). Recomendado: Pressão Alta para sufocar a saída.';
    } else {
      recommendation =
          'Equipa equilibrada (OVR ${opp.forcaEfetiva}). Em ${home.pitchType.label}, Jogo Duro ou Equilibrado rende bem.';
    }
    final starLine = star != null
        ? ' Atenção a ${star.nome} (${star.posicao.shortLabel}, OVR ${star.overall}).'
        : '';
    final report = '${opp.nome}: $recommendation$starLine (+3 força tática aplicada!)';

    final next = state.copyWith(
      dinheiro: state.dinheiro - cost,
      espiouEstaSemana: true,
      relatorioAdversario: report,
      bonusProximoJogo: state.bonusProximoJogo + 3,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Relatório de Olheiro: ${opp.nome}',
          detalhe: report,
        ),
        ...state.historico.take(119),
      ],
    );
    return (next, 'Relatório pronto! +3 de preparação tática para o jogo.');
  }

  /// Reunião de Balneário (Treinador): disponível a cada 3 jornadas ou em crise
  (CareerState, String) holdTeamMeeting(CareerState state, String tone) {
    final cooldownOk =
        (state.jornadaAtual - state.ultimaReuniaoJornada) >= 3 || state.emCrise;
    if (!cooldownOk) {
      return (
        state,
        'Já fizeste uma reunião recentemente. Aguarda mais jornadas.'
      );
    }

    if (tone == 'unir') {
      return (
        state.copyWith(
          ultimaReuniaoJornada: state.jornadaAtual,
          relacaoBalneario: state.relacaoBalneario + 10,
          moralGeral: state.moralGeral + 9,
          nivelDisciplina: state.nivelDisciplina - 4,
          manchetes: [
            'Balneário unido: ${state.managerOrPlayerName} fechou o grupo antes da jornada.',
            ...state.manchetes.take(7),
          ],
        ),
        'Reunião inspiradora! +10 Balneário e +9 Moral!'
      );
    } else if (tone == 'exigir') {
      return (
        state.copyWith(
          ultimaReuniaoJornada: state.jornadaAtual,
          bonusProximoJogo: state.bonusProximoJogo + 4,
          nivelDisciplina: state.nivelDisciplina + 8,
          relacaoBalneario: state.relacaoBalneario - 4,
          relacaoDirecao: state.relacaoDirecao + 5,
        ),
        'Discurso duro no balneário! +4 força para o jogo e +8 Disciplina.'
      );
    } else {
      final updatedTeams = state.equipas.map((t) {
        if (t.id != state.userTeamId) return t;
        return t.copyWith(
          plantel: t.plantel
              .map((p) => p.copyWith(energia: p.energia + 12, moral: p.moral + 5))
              .toList(),
        );
      }).toList();
      return (
        state.copyWith(
          ultimaReuniaoJornada: state.jornadaAtual,
          energiaPessoal: state.energiaPessoal + 10,
          moralGeral: state.moralGeral + 6,
          relacaoBalneario: state.relacaoBalneario + 6,
          equipas: updatedTeams,
        ),
        'Dia de folga extra concedido! +12 Energia a todo o plantel!'
      );
    }
  }

  (CareerState, String) setCaptain(CareerState state, String playerId) {
    final team = state.userTeam;
    final target = team.plantel.firstWhere((p) => p.id == playerId);
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.id == playerId ? p.copyWith(moral: p.moral + 10) : p)
            .toList(),
      );
    }).toList();
    return (
      state.copyWith(
        capitaoId: playerId,
        relacaoBalneario: state.relacaoBalneario + 4,
        equipas: updatedTeams,
      ),
      '${target.nome} é o novo Capitão de Equipa!'
    );
  }

  /// Rotina Trabalho + Futebol (Modo Jogador)
  (CareerState, String) setPlayerJob(CareerState state, String jobKey) {
    if (jobKey == 'personal_online' && state.reputacao < 50) {
      return (
        state,
        'Precisas de pelo menos 50 de Reputação para abrir o teu projeto de Treino Online!'
      );
    }
    final label = switch (jobKey) {
      'sem_emprego' => 'Foco Total no Futebol (€0/mês, +8 Energia/jorn.)',
      'armazem' => 'Turno no Armazém (+€620/mês, -13 Energia/jorn.)',
      'personal_online' => 'Treino Online (+€780/mês, -4 Energia/jorn.)',
      _ => 'Part-Time no Café (+€360/mês, -6 Energia/jorn.)',
    };
    return (
      state.copyWith(empregoAtual: jobKey),
      'Rotina semanal alterada: $label.'
    );
  }

  /// Desbloquear Habilidade Especial com impacto real nos Mini-Jogos 2D (Modo Jogador)
  (CareerState, String) unlockPlayerSkill(CareerState state, String skillKey) {
    if (state.habilidadesJogador.contains(skillKey)) {
      return (state, 'Já dominas esta habilidade especial!');
    }
    const cost = 400;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para treinar esta especialidade.');
    }

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.map((p) {
          if (p.id != state.userPlayerId) return p;
          if (skillKey == 'pe_canhao') return p.copyWith(remate: p.remate + 4);
          if (skillKey == 'mestre_curva') return p.copyWith(passe: p.passe + 4);
          if (skillKey == 'pulmao_aco') {
            return p.copyWith(velocidade: p.velocidade + 3);
          }
          if (skillKey == 'cabeca_ouro') {
            return p.copyWith(remate: p.remate + 3);
          }
          if (skillKey == 'muralha') {
            return p.copyWith(defesa: p.defesa + 4);
          }
          return p.copyWith(remate: p.remate + 2, passe: p.passe + 2);
        }).toList(),
      );
    }).toList();

    final title = switch (skillKey) {
      'pe_canhao' => 'Pé Canhão (remates mais rápidos e imunes à lama)',
      'mestre_curva' => 'Mestre da Trivela (curva extra em livres e cantos)',
      'sangue_frio' => 'Sangue Frio (GR mais lento nos penáltis e 1v1)',
      'pulmao_aco' => 'Pulmão de Aço (desgaste físico muito menor)',
      'cabeca_ouro' => 'Cabeça de Ouro (zona verde maior nos cabeceamentos)',
      'muralha' => 'Muralha (mais reflexos nas defesas decisivas)',
      _ => skillKey,
    };

    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        habilidadesJogador: [...state.habilidadesJogador, skillKey],
        reputacao: state.reputacao + 5,
        equipas: updatedTeams,
        manchetes: [
          '${state.managerOrPlayerName} aperfeiçoou uma nova arma em campo: $title!',
          ...state.manchetes.take(7),
        ],
      ),
      'Habilidade desbloqueada: $title!'
    );
  }

  /// Metas individuais diferenciadas por posição do campo (Modo Jogador)
  static ({String shortTitle, String fullLabel, int raise, int fansDelta})
      playerPromiseInfo(PlayerPosition pos, String promiseKey) {
    switch (pos) {
      case PlayerPosition.gr:
        switch (promiseKey) {
          case 'meta_estrela':
            return (
              shortTitle: 'Muralha (Top 3 Def.)',
              fullLabel: 'Muralha da Liga (Top 3 melhor defesa)',
              raise: 140,
              fansDelta: 10,
            );
          case 'meta_titular':
            return (
              shortTitle: 'Dono da Baliza',
              fullLabel: 'Dono da Baliza (14+ jogos e defesa sólida)',
              raise: 80,
              fansDelta: 6,
            );
          default:
            return (
              shortTitle: 'Seguro na Baliza',
              fullLabel: 'Seguro na Baliza (10+ jogos sem descer)',
              raise: 40,
              fansDelta: 2,
            );
        }
      case PlayerPosition.def:
        switch (promiseKey) {
          case 'meta_estrela':
            return (
              shortTitle: 'Patrão da Defesa',
              fullLabel: 'Patrão da Defesa (Top 3 defesa + 3 G/A)',
              raise: 140,
              fansDelta: 10,
            );
          case 'meta_titular':
            return (
              shortTitle: 'Xerife Titular',
              fullLabel: 'Xerife Titular (14+ jogos na metade superior)',
              raise: 80,
              fansDelta: 6,
            );
          default:
            return (
              shortTitle: 'Raça Defensiva',
              fullLabel: 'Raça Defensiva (10+ jogos sem descer)',
              raise: 40,
              fansDelta: 2,
            );
        }
      case PlayerPosition.med:
        switch (promiseKey) {
          case 'meta_estrela':
            return (
              shortTitle: 'Maestro (8+ G/A)',
              fullLabel: 'Maestro da Série (8+ G/A e 4+ assistências)',
              raise: 140,
              fansDelta: 10,
            );
          case 'meta_titular':
            return (
              shortTitle: 'Motor (5+ G/A)',
              fullLabel: 'Motor da Equipa (5+ G/A ou Top 6)',
              raise: 80,
              fansDelta: 6,
            );
          default:
            return (
              shortTitle: 'Pulmão do Meio',
              fullLabel: 'Pulmão do Meio (10+ jogos sem descer)',
              raise: 40,
              fansDelta: 2,
            );
        }
      case PlayerPosition.ava:
        switch (promiseKey) {
          case 'meta_estrela':
            return (
              shortTitle: 'Matador (12+ G/A)',
              fullLabel: 'Matador da Liga (12+ G/A ou 10+ golos)',
              raise: 140,
              fansDelta: 10,
            );
          case 'meta_titular':
            return (
              shortTitle: 'Goleador (6+ G/A)',
              fullLabel: 'Goleador Regular (6+ golos/assistências)',
              raise: 80,
              fansDelta: 6,
            );
          default:
            return (
              shortTitle: 'Frente de Ataque',
              fullLabel: 'Frente de Ataque (3+ golos e manutenção)',
              raise: 40,
              fansDelta: 2,
            );
        }
    }
  }

  (CareerState, String) setSeasonPromise(CareerState state, String promiseKey) {
    final isPlayer = state.mode == GameMode.jogador;
    if (isPlayer) {
      final pos = state.userPlayer?.posicao ?? PlayerPosition.ava;
      final info = playerPromiseInfo(pos, promiseKey);
      final salaryRaise = info.raise;
      final fansDelta = info.fansDelta;
      final label = info.fullLabel;

      int newSalary = 220 + salaryRaise;
      final updatedTeams = state.equipas.map((team) {
        if (team.id != state.userTeamId) return team;
        return team.copyWith(
          plantel: team.plantel.map((p) {
            if (p.id != state.userPlayerId) return p;
            newSalary = p.salarioJogo + salaryRaise;
            return p.copyWith(salarioJogo: newSalary);
          }).toList(),
        );
      }).toList();

      final next = state.copyWith(
        promessaEpoca: promiseKey,
        relacaoAdeptos: state.relacaoAdeptos + fansDelta,
        relacaoDirecao: state.relacaoDirecao + 5,
        equipas: updatedTeams,
        manchetes: [
          '${state.managerOrPlayerName} assinou nova meta: "$label" (+€$salaryRaise/mês de aumento, salário agora €$newSalary/mês).',
          ...state.manchetes.take(7),
        ],
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Meta Pessoal & Aumento Salarial',
            detalhe:
                'Meta: $label • Aumento imediato de +€$salaryRaise/mês (novo salário: €$newSalary/mês, pago a cada 4 jornadas).',
          ),
          ...state.historico.take(119),
        ],
      );
      return (
        next,
        'Meta negociada: $label (+€$salaryRaise/mês no salário → €$newSalary/mês)!'
      );
    }

    int cashBonus;
    int fansDelta;
    String label;
    switch (promiseKey) {
      case 'titulo':
        cashBonus = 600;
        fansDelta = 10;
        label = 'Lutar pelo Título (1.º lugar)';
        break;
      case 'subida':
        cashBonus = 320;
        fansDelta = 6;
        label = 'Lutar pela Subida (Top 3)';
        break;
      default:
        cashBonus = 120;
        fansDelta = 0;
        label = 'Garantir Manutenção Segura';
        break;
    }

    final next = state.copyWith(
      promessaEpoca: promiseKey,
      dinheiro: state.dinheiro + cashBonus,
      relacaoAdeptos: state.relacaoAdeptos + fansDelta,
      relacaoDirecao: state.relacaoDirecao + 5,
      manchetes: [
        '${state.managerOrPlayerName} promete à Direção: "$label" (+€$cashBonus de orçamento).',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Promessa à Direção',
          detalhe: '$label • Bónus imediato: +€$cashBonus.',
        ),
        ...state.historico.take(119),
      ],
    );
    return (next, 'Objetivo registado: $label (+€$cashBonus)!');
  }

  (CareerState, String?) toggleStarter(CareerState state, String playerId) {
    final team = state.userTeam;
    final target = team.plantel.firstWhere((p) => p.id == playerId);
    if (target.estaLesionado) {
      return (
        state,
        '${target.nome} está lesionado (${target.lesaoJornadas} jorn.) e não pode ir a jogo.'
      );
    }
    if (target.estaSuspenso) {
      return (
        state,
        '${target.nome} cumpre suspensão (${target.suspensoJornadas} jorn.) e não pode ser titular.'
      );
    }

    final currentStarters =
        team.plantel.where((p) => p.titular && !p.estaIndisponivel).length;
    if (!target.titular && currentStarters >= 11) {
      return (
        state,
        'Já tens 11 titulares! Tira primeiro um titular antes de colocar ${target.nome}.'
      );
    }

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.id == playerId ? p.copyWith(titular: !p.titular) : p)
            .toList(),
      );
    }).toList();

    return (state.copyWith(equipas: updatedTeams), null);
  }

  (CareerState, String) autoPickBestEleven(CareerState state) {
    final team = state.userTeam;
    final available =
        team.plantel.where((p) => !p.estaIndisponivel).toList();
    if (available.isEmpty) {
      return (state, 'Sem jogadores disponíveis para montar o 11.');
    }

    int score(Player p) => p.overall * 2 + (p.energia ~/ 5);
    available.sort((a, b) => score(b).compareTo(score(a)));

    final targetCounts = switch (state.formacao) {
      Formation.f442 => {
          PlayerPosition.gr: 1,
          PlayerPosition.def: 4,
          PlayerPosition.med: 4,
          PlayerPosition.ava: 2,
        },
      Formation.f433 => {
          PlayerPosition.gr: 1,
          PlayerPosition.def: 4,
          PlayerPosition.med: 3,
          PlayerPosition.ava: 3,
        },
      Formation.f352 => {
          PlayerPosition.gr: 1,
          PlayerPosition.def: 3,
          PlayerPosition.med: 5,
          PlayerPosition.ava: 2,
        },
      Formation.f4231 => {
          PlayerPosition.gr: 1,
          PlayerPosition.def: 4,
          PlayerPosition.med: 5,
          PlayerPosition.ava: 1,
        },
      Formation.f532 => {
          PlayerPosition.gr: 1,
          PlayerPosition.def: 5,
          PlayerPosition.med: 3,
          PlayerPosition.ava: 2,
        },
    };

    final chosenIds = <String>{};
    for (final entry in targetCounts.entries) {
      final matching = available
          .where((p) => p.posicao == entry.key && !chosenIds.contains(p.id))
          .take(entry.value);
      for (final p in matching) {
        chosenIds.add(p.id);
      }
    }
    for (final p in available) {
      if (chosenIds.length >= 11) break;
      chosenIds.add(p.id);
    }

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.copyWith(titular: chosenIds.contains(p.id)))
            .toList(),
      );
    }).toList();

    return (
      state.copyWith(
        equipas: updatedTeams,
        posicoesTaticas: const {},
      ),
      'Melhor 11 selecionado automaticamente (${state.formacao.label})!'
    );
  }

  CareerState updatePlayerPitchPosition(
    CareerState state,
    String playerId,
    double x,
    double y,
  ) {
    final next = Map<String, List<double>>.from(state.posicoesTaticas);
    next[playerId] = [x.clamp(0.08, 0.92), y.clamp(0.10, 0.92)];
    return state.copyWith(posicoesTaticas: next);
  }

  (CareerState, String) swapPlayersInSquad(
    CareerState state,
    String playerAId,
    String playerBId,
  ) {
    if (playerAId == playerBId) return (state, '');
    final team = state.userTeam;
    final pA = team.plantel.firstWhere((p) => p.id == playerAId);
    final pB = team.plantel.firstWhere((p) => p.id == playerBId);

    if (pA.estaIndisponivel && !pA.titular) {
      return (state, '${pA.nome} está indisponível (lesão/suspensão).');
    }
    if (pB.estaIndisponivel && !pB.titular) {
      return (state, '${pB.nome} está indisponível (lesão/suspensão).');
    }

    // Trocar coordenadas no relvado entre os dois jogadores
    final nextPositions = Map<String, List<double>>.from(state.posicoesTaticas);
    final posA = nextPositions[playerAId];
    final posB = nextPositions[playerBId];

    // Se ambos são titulares, trocam de posição no campo (e ordem no plantel)
    if (pA.titular && pB.titular) {
      if (posA != null) {
        nextPositions[playerBId] = posA;
      } else {
        nextPositions.remove(playerBId);
      }
      if (posB != null) {
        nextPositions[playerAId] = posB;
      } else {
        nextPositions.remove(playerAId);
      }
      final updatedTeams = state.equipas.map((t) {
        if (t.id != state.userTeamId) return t;
        final list = List<Player>.from(t.plantel);
        final iA = list.indexWhere((p) => p.id == playerAId);
        final iB = list.indexWhere((p) => p.id == playerBId);
        if (iA != -1 && iB != -1) {
          final tmp = list[iA];
          list[iA] = list[iB];
          list[iB] = tmp;
        }
        return t.copyWith(plantel: list);
      }).toList();
      return (
        state.copyWith(equipas: updatedTeams, posicoesTaticas: nextPositions),
        'Posições trocadas: ${pA.nome} <-> ${pB.nome}.'
      );
    }

    // Um é titular e o outro é suplente -> troca direta herdando a posição no relvado!
    final starter = pA.titular ? pA : pB;
    final sub = pA.titular ? pB : pA;
    final starterPos = nextPositions.remove(starter.id);
    if (starterPos != null) {
      nextPositions[sub.id] = starterPos;
    }

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.map((p) {
          if (p.id == starter.id) return p.copyWith(titular: false);
          if (p.id == sub.id) return p.copyWith(titular: true);
          return p;
        }).toList(),
      );
    }).toList();

    return (
      state.copyWith(equipas: updatedTeams, posicoesTaticas: nextPositions),
      '${sub.nome} entrou no 11 no lugar de ${starter.nome}!'
    );
  }

  int estimatePlayerSaleValue(Player p) {
    final base = 140 + (p.overall - 50).clamp(0, 35) * 16;
    final ageFactor = p.idade <= 23 ? 1.2 : (p.idade >= 32 ? 0.7 : 1.0);
    return (base * ageFactor).round();
  }

  (CareerState, String) sellPlayer(CareerState state, String playerId) {
    final team = state.userTeam;
    if (team.plantel.length <= 13) {
      return (
        state,
        'Precisas de manter pelo menos 13 jogadores no plantel para competir.'
      );
    }
    final target = team.plantel.firstWhere((p) => p.id == playerId);
    if (target.isUser) {
      return (state, 'Não podes vender o teu próprio jogador.');
    }
    final value = estimatePlayerSaleValue(target);
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.where((p) => p.id != playerId).toList(),
      );
    }).toList();

    return (
      state.copyWith(
        dinheiro: state.dinheiro + value,
        relacaoDirecao: state.relacaoDirecao + 3,
        relacaoBalneario: state.relacaoBalneario - 2,
        equipas: updatedTeams,
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Venda de ${target.nome}',
            detalhe: 'Transferido por +€$value (OVR ${target.overall}).',
          ),
          ...state.historico.take(119),
        ],
      ),
      '${target.nome} vendido por +€$value!'
    );
  }

  CareerState selectSponsor(CareerState state, Sponsor sponsor) {
    return state.copyWith(
      patrocinador: sponsor,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Novo Patrocinador',
          detalhe:
              'Acordo com ${sponsor.nome} (€${sponsor.valorPorJogo}/jogo).',
        ),
        ...state.historico.take(119),
      ],
    );
  }

  (CareerState, String) buyItem(CareerState state, String itemKey) {
    switch (itemKey) {
      case 'fisio':
        const cost = 180;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final updatedTeams = state.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(
            plantel: t.plantel
                .map((p) => p.copyWith(
                      energia: p.energia + 22,
                      lesaoJornadas: p.lesaoJornadas > 0 ? p.lesaoJornadas - 1 : 0,
                    ))
                .toList(),
          );
        }).toList();
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            energiaPessoal: state.energiaPessoal + 25,
            equipas: updatedTeams,
          ),
          'Sessão de fisioterapia aplicada! Energia recuperada.'
        );

      case 'relvado':
        const cost = 1200;
        if (state.nivelRelvado >= 3) {
          return (state, 'O relvado já está no nível máximo!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final nextLevel = state.nivelRelvado + 1;
        final nextPitch = nextLevel == 2 ? PitchType.sintetico : PitchType.relvaNatural;
        final updatedTeams = state.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(pitchType: nextPitch);
        }).toList();
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            nivelRelvado: nextLevel,
            relacaoAdeptos: state.relacaoAdeptos + 8,
            relacaoDirecao: state.relacaoDirecao + 6,
            equipas: updatedTeams,
          ),
          'Campo melhorado para ${nextPitch.label}!'
        );

      case 'chuteiras':
        const cost = 450;
        if (state.nivelChuteiras >= 3) {
          return (state, 'Já tens as melhores chuteiras da distrital!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final updatedTeams = state.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(
            plantel: t.plantel.map((p) {
              if (p.id != state.userPlayerId) return p;
              return p.copyWith(
                remate: p.remate + 4,
                velocidade: p.velocidade + 3,
              );
            }).toList(),
          );
        }).toList();
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            nivelChuteiras: state.nivelChuteiras + 1,
            equipas: updatedTeams,
          ),
          'Chuteiras novas compradas! +4 Remate, +3 Velocidade.'
        );

      case 'treino_privado':
        const cost = 300;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final updatedTeams = state.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(
            plantel: t.plantel.map((p) {
              if (p.id != state.userPlayerId) return p;
              return p.copyWith(
                remate: p.remate + 2,
                passe: p.passe + 2,
                velocidade: p.velocidade + 2,
                defesa: p.defesa + 2,
              );
            }).toList(),
          );
        }).toList();
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            equipas: updatedTeams,
          ),
          'Treino individual concluído! +2 em todos os atributos.'
        );

      case 'energetico':
        const cost = 60;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final updatedTeams = state.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(
            plantel: t.plantel.map((p) {
              if (p.id != state.userPlayerId) return p;
              return p.copyWith(energia: p.energia + 35);
            }).toList(),
          );
        }).toList();
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            energiaPessoal: state.energiaPessoal + 35,
            equipas: updatedTeams,
          ),
          'Bebida energética tomada! +35 Energia imediata.'
        );

      case 'jantar_colegas':
        const cost = 140;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            relacaoBalneario: state.relacaoBalneario + 12,
            moralGeral: state.moralGeral + 8,
            manchetes: [
              '${state.managerOrPlayerName} pagou jantar ao plantel do ${state.userTeam.nome}.',
              ...state.manchetes.take(7),
            ],
          ),
          'Jantar com os colegas! +12 Balneário e +8 Moral.'
        );

      case 'oferta_adeptos':
        const cost = 200;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            relacaoAdeptos: state.relacaoAdeptos + 14,
            moralGeral: state.moralGeral + 6,
            manchetes: [
              'Adeptos do ${state.userTeam.nome} rendidos ao gesto de ${state.managerOrPlayerName}!',
              ...state.manchetes.take(7),
            ],
          ),
          'Camisolas oferecidas à bancada! +14 Adeptos.'
        );

      case 'bar_clube':
        const cost = 700;
        if (state.nivelBar >= 3) {
          return (state, 'O Bar do Clube já está no nível máximo!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final nextBar = state.nivelBar + 1;
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            nivelBar: nextBar,
            relacaoAdeptos: state.relacaoAdeptos + 6,
            reputacao: state.reputacao + 3,
          ),
          'Bar / Sede do Clube melhorado para Nível $nextBar (+receita por jogo em casa)!'
        );

      case 'academia_infra':
        const cost = 850;
        if (state.nivelAcademia >= 3) {
          return (state, 'O Centro de Formação já está no nível máximo!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final nextAcad = state.nivelAcademia + 1;
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            nivelAcademia: nextAcad,
            relacaoDirecao: state.relacaoDirecao + 7,
            reputacao: state.reputacao + 4,
          ),
          'Centro de Formação melhorado para Nível $nextAcad (jovens com mais qualidade)!'
        );

      case 'agente':
        const cost = 550;
        if (state.nivelAgente >= 3) {
          return (state, 'Já tens o melhor Agente Desportivo da região!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        final nextAg = state.nivelAgente + 1;
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            nivelAgente: nextAg,
            reputacao: state.reputacao + 5,
          ),
          'Agente Desportivo evoluído para Nível $nextAg (+salário/mês e melhores propostas)!'
        );

      case 'relogio':
        const cost = 350;
        if (state.bensPessoais.contains('relogio')) {
          return (state, 'Já compraste este item!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            bensPessoais: [...state.bensPessoais, 'relogio'],
            reputacao: state.reputacao + 6,
            moralGeral: state.moralGeral + 5,
          ),
          'Relógio Desportivo comprado! +6 Reputação e +5 Moral.'
        );

      case 'carro':
        const cost = 1100;
        if (state.bensPessoais.contains('carro')) {
          return (state, 'Já compraste o teu carro!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            bensPessoais: [...state.bensPessoais, 'carro'],
            reputacao: state.reputacao + 12,
            moralGeral: state.moralGeral + 8,
            relacaoBalneario: state.relacaoBalneario + 5,
          ),
          'Carro novo comprado! +12 Reputação e +8 Moral.'
        );

      case 'cafe_vila':
        const cost = 1600;
        if (state.bensPessoais.contains('cafe_vila')) {
          return (state, 'Já és sócio do Café da Vila!');
        }
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            bensPessoais: [...state.bensPessoais, 'cafe_vila'],
            reputacao: state.reputacao + 10,
            relacaoAdeptos: state.relacaoAdeptos + 8,
          ),
          'Investiste no Café da Vila! Rende +€75 passivos em todas as jornadas!'
        );

      case 'jantar_familia':
        const cost = 80;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            relacaoVidaPessoal: state.relacaoVidaPessoal + 16,
            moralGeral: state.moralGeral + 8,
          ),
          'Jantar especial em família! +16 Vida Pessoal e +8 Moral.'
        );

      case 'escapadinha':
        const cost = 240;
        if (state.dinheiro < cost) return (state, 'Saldo insuficiente (€$cost).');
        return (
          state.copyWith(
            dinheiro: state.dinheiro - cost,
            relacaoVidaPessoal: state.relacaoVidaPessoal + 28,
            energiaPessoal: state.energiaPessoal + 15,
            moralGeral: state.moralGeral + 12,
          ),
          'Fim de semana relaxante! +28 Vida Pessoal, +15 Energia e +12 Moral.'
        );

      default:
        return (state, 'Item desconhecido.');
    }
  }

  (CareerState, String) setTicketPrice(CareerState state, int price) {
    final label = price == 3
        ? 'Bilhete Popular (€3 — mais adeptos, receita moderada)'
        : (price == 8
            ? 'Bilhete Premium (€8 — maior receita, adeptos mais exigentes)'
            : 'Bilhete Normal (€5 — equilibrado)');
    return (
      state.copyWith(precoBilhete: price),
      'Preço dos bilhetes atualizado: $label.'
    );
  }

  (CareerState, String) takeBankLoan(CareerState state) {
    if (state.dividaBanco > 0) {
      return (state, 'Já tens um empréstimo ativo (€${state.dividaBanco} em dívida).');
    }
    return (
      state.copyWith(
        dinheiro: state.dinheiro + 1500,
        dividaBanco: 1800,
        prestacaoJornada: 180,
        relacaoDirecao: state.relacaoDirecao - 4,
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Empréstimo Bancário (+€1500)',
            detalhe: 'Prestação de €180/jornada até liquidar €1800.',
          ),
          ...state.historico.take(119),
        ],
      ),
      'Empréstimo de €1500 aprovado! Vais pagar €180/jornada (total €1800).'
    );
  }

  (CareerState, String) repayBankLoan(CareerState state) {
    if (state.dividaBanco <= 0) {
      return (state, 'Não tens qualquer dívida bancária ativa.');
    }
    if (state.dinheiro < state.dividaBanco) {
      return (state, 'Saldo insuficiente para liquidar €${state.dividaBanco}.');
    }
    final paid = state.dividaBanco;
    final base = state.copyWith(
      dinheiro: state.dinheiro - paid,
      dividaBanco: 0,
      prestacaoJornada: 0,
      relacaoDirecao: state.relacaoDirecao + 6,
      reputacao: state.reputacao + 3,
    );
    return (
      evaluateAchievements(base, repaidLoan: true),
      'Empréstimo liquidado antecipadamente (-€$paid)! Clube livre de dívidas.'
    );
  }

  /// Dia de Fecho de Mercado (Deadline Day): jornadas 6 e 16
  bool isDeadlineDay(CareerState state) =>
      !state.epocaTerminada &&
      (state.jornadaAtual == 6 || state.jornadaAtual == 16);

  /// Avalia e desbloqueia Habilidades Especiais por mérito e rendimento em campo (sem compra a dinheiro!)
  CareerState evaluatePlayerSkillUnlocks(CareerState state) {
    if (state.mode != GameMode.jogador) return state;
    final current = List<String>.from(state.habilidadesJogador);
    final up = state.userPlayer;
    final goals = state.carreiraGolosJogador;
    final assists = state.carreiraAssistenciasJogador;
    final games = state.carreiraJogos;
    final isDefOrGk = up != null &&
        (up.posicao == PlayerPosition.def || up.posicao == PlayerPosition.gr);

    final newlyUnlocked = <String>[];
    void grantSkill(String key) {
      if (!current.contains(key)) {
        current.add(key);
        newlyUnlocked.add(key);
      }
    }

    if (goals >= 8) grantSkill('pe_canhao');
    if (assists >= 6) grantSkill('mestre_curva');
    if (state.recordeMelhorNota >= 8.5 || state.reputacao >= 55) {
      grantSkill('sangue_frio');
    }
    if (games >= 15) grantSkill('pulmao_aco');
    if (goals >= 5 && games >= 10) grantSkill('cabeca_ouro');
    if (state.recordeSerieInvicta >= 5 ||
        state.carreiraCortesJogador >= 25 ||
        (isDefOrGk && games >= 12)) {
      grantSkill('muralha');
    }

    if (newlyUnlocked.isEmpty) return state;

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.map((p) {
          if (p.id != state.userPlayerId) return p;
          var np = p;
          for (final sk in newlyUnlocked) {
            if (sk == 'pe_canhao') np = np.copyWith(remate: np.remate + 4);
            if (sk == 'mestre_curva') np = np.copyWith(passe: np.passe + 4);
            if (sk == 'pulmao_aco') {
              np = np.copyWith(velocidade: np.velocidade + 3);
            }
            if (sk == 'cabeca_ouro') np = np.copyWith(remate: np.remate + 3);
            if (sk == 'muralha') np = np.copyWith(defesa: np.defesa + 4);
          }
          return np;
        }).toList(),
      );
    }).toList();

    String skillName(String k) => switch (k) {
          'pe_canhao' => 'Pé Canhão',
          'mestre_curva' => 'Mestre da Trivela',
          'sangue_frio' => 'Sangue Frio',
          'pulmao_aco' => 'Pulmão de Aço',
          'cabeca_ouro' => 'Cabeça de Ouro',
          'muralha' => 'Muralha',
          _ => k,
        };
    final labels = newlyUnlocked.map(skillName).join(', ');

    return state.copyWith(
      habilidadesJogador: current,
      reputacao: state.reputacao + (newlyUnlocked.length * 4),
      equipas: updatedTeams,
      manchetes: [
        'Evolução em campo! ${state.managerOrPlayerName} conquistou por mérito: $labels!',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Habilidade Desbloqueada: $labels',
          detalhe: 'Conquistada por rendimento e regularidade em campo!',
        ),
        ...state.historico.take(119),
      ],
    );
  }

  /// Avalia e desbloqueia conquistas/medalhas automaticamente
  CareerState evaluateAchievements(
    CareerState state, {
    bool won = false,
    bool cleanSheet = false,
    bool isDerby = false,
    int userGoals = 0,
    bool wonCup = false,
    bool wonTacaPortugal = false,
    bool repaidLoan = false,
  }) {
    state = evaluatePlayerSkillUnlocks(state);
    final unlocked = List<String>.from(state.conquistasDesbloqueadas);
    final newTitles = <String>[];

    void grant(String id) {
      if (!unlocked.contains(id)) {
        unlocked.add(id);
        final def = AchievementsData.byId(id);
        if (def != null) newTitles.add(def.titulo);
      }
    }

    if (won || state.carreiraVitorias > 0) grant('primeira_vitoria');
    if (state.emChamas) grant('em_chamas');
    if (won && cleanSheet) grant('muralha');
    if (userGoals >= 4) grant('goleada');
    if (won && isDerby) grant('rei_derbi');
    if (wonCup || (state.tacaDistrital?.campeaoTaca ?? false)) {
      grant('taca_distrital');
    }
    if (wonTacaPortugal) grant('tomba_gigantes');
    if (state.epocaTerminada && state.posicaoAtual == 1) {
      grant('campeao_distrital');
      if (state.tacaDistrital?.campeaoTaca ?? false) grant('dobradinha');
    }
    if (NationalLeaguesData.isNationalDivision(state.divisaoId)) {
      grant('rumo_nacionais');
    }
    if (state.dinheiro >= 5000) grant('magnata');
    if (repaidLoan) grant('sem_dividas');
    if (state.reputacao >= 80) grant('lenda_vila');
    if (state.habilidadesJogador.length >= 2) grant('mestre_habilidades');
    if (state.carreiraGolosJogador >= 10) grant('artilheiro_10');
    if (state.carreiraJogos >= 25) grant('veterano_25');
    if (state.reputacao >= 75) grant('mestre_imprensa');
    if (state.relacaoDirecao >= 80 && state.relacaoBalneario >= 80) {
      grant('senhor_tatica');
    }
    if (state.habilidadesJogador.length >= 3) grant('colecionador_skills');
    if (state.formaRecente.length == 5 && !state.formaRecente.contains('D')) {
      grant('muralha_ferro');
    }
    if (state.reformadoComoJogador) grant('lenda_banco');

    if (newTitles.isEmpty) return state;
    return state.copyWith(
      conquistasDesbloqueadas: unlocked,
      manchetes: [
        'Medalha desbloqueada: ${newTitles.join(", ")}!',
        ...state.manchetes.take(7),
      ],
    );
  }

  /// Resolver pedido individual de um jogador no balneário (Modo Treinador)
  (CareerState, String) resolvePlayerRequest(CareerState state, String action) {
    final pid = state.pedidoJogadorId;
    if (pid == null) return (state, 'Sem pedido ativo.');
    final team = state.userTeam;
    final idx = team.plantel.indexWhere((p) => p.id == pid);
    if (idx == -1) {
      return (state.copyWith(clearPedidoJogador: true), 'Pedido encerrado.');
    }
    final player = team.plantel[idx];

    if (action == 'vender') {
      final (soldState, msg) = sellPlayer(state, pid);
      return (soldState.copyWith(clearPedidoJogador: true), msg);
    }

    if (action == 'titular') {
      if (player.estaIndisponivel) {
        return (
          state.copyWith(clearPedidoJogador: true),
          '${player.nome} está indisponível nesta jornada.'
        );
      }
      final starters =
          team.plantel.where((p) => p.titular && !p.estaIndisponivel).toList();
      String? dropId;
      if (!player.titular && starters.length >= 11) {
        final samePos = starters
            .where((p) => p.posicao == player.posicao)
            .toList()
          ..sort((a, b) => a.overall.compareTo(b.overall));
        dropId = samePos.isNotEmpty ? samePos.first.id : starters.last.id;
      }
      final updatedTeams = state.equipas.map((t) {
        if (t.id != state.userTeamId) return t;
        return t.copyWith(
          plantel: t.plantel.map((p) {
            if (p.id == pid) return p.copyWith(titular: true, moral: p.moral + 14);
            if (p.id == dropId) return p.copyWith(titular: false);
            return p;
          }).toList(),
        );
      }).toList();
      return (
        state.copyWith(
          clearPedidoJogador: true,
          relacaoBalneario: state.relacaoBalneario + 6,
          equipas: updatedTeams,
        ),
        '${player.nome} entrou no 11 titular! Moral disparou (+14).'
      );
    }

    if (action == 'prometer') {
      final updatedTeams = state.equipas.map((t) {
        if (t.id != state.userTeamId) return t;
        return t.copyWith(
          plantel: t.plantel
              .map((p) => p.id == pid ? p.copyWith(moral: p.moral + 6) : p)
              .toList(),
        );
      }).toList();
      return (
        state.copyWith(
          clearPedidoJogador: true,
          relacaoBalneario: state.relacaoBalneario + 3,
          equipas: updatedTeams,
        ),
        'Conversaste com ${player.nome} e prometeste oportunidades em breve.'
      );
    }

    // recusar
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.id == pid ? p.copyWith(moral: p.moral - 10) : p)
            .toList(),
      );
    }).toList();
    return (
      state.copyWith(
        clearPedidoJogador: true,
        nivelDisciplina: state.nivelDisciplina + 6,
        relacaoBalneario: state.relacaoBalneario - 3,
        equipas: updatedTeams,
      ),
      'Impuseste autoridade a ${player.nome} (+6 Disciplina).'
    );
  }

  (CareerState, String) triggerMatchBonus(CareerState state) {
    if (state.premioJogoAtivo) {
      return (state, 'Já prometeste um prémio de jogo para esta jornada!');
    }
    const cost = 250;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para o prémio de jogo.');
    }
    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        premioJogoAtivo: true,
        bonusProximoJogo: state.bonusProximoJogo + 4,
        relacaoBalneario: state.relacaoBalneario + 8,
        moralGeral: state.moralGeral + 6,
      ),
      'Prémio de jogo prometido ao plantel (-€250): +4 força na próxima jornada!'
    );
  }

  (CareerState, String) promoteYouthPlayer(CareerState state) {
    if (state.jovemPromovidoEstaEpoca) {
      return (state, 'Já promoveste um jovem da formação esta época.');
    }
    const cost = 150;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para inscrever o jovem.');
    }
    final positions = [
      PlayerPosition.def,
      PlayerPosition.med,
      PlayerPosition.ava,
    ];
    final pos = positions[_rng.nextInt(positions.length)];
    const firstNames = ['Tomás', 'Martim', 'Rodrigo', 'Afonso', 'Duarte', 'Dinis', 'Simão'];
    const lastNames = ['Ferreira', 'Silva', 'Mendes', 'Teixeira', 'Sousa', 'Oliveira', 'Costa'];
    final nome =
        '${firstNames[_rng.nextInt(firstNames.length)]} ${lastNames[_rng.nextInt(lastNames.length)]}';
    final acadBonus = (state.nivelAcademia - 1) * 3;
    final baseOvr =
        (state.userTeam.forcaBase + acadBonus + _rng.nextInt(7) - 1)
            .clamp(54, 83);

    final youth = Player(
      id: 'youth_${state.epoca}_${DateTime.now().millisecondsSinceEpoch % 10000}',
      nome: nome,
      posicao: pos,
      idade: 17 + _rng.nextInt(2),
      remate: (baseOvr + (pos == PlayerPosition.ava ? 6 : -3)).clamp(40, 84),
      passe: (baseOvr + (pos == PlayerPosition.med ? 6 : 0)).clamp(40, 84),
      velocidade: (baseOvr + 4).clamp(45, 86),
      defesa: (baseOvr + (pos == PlayerPosition.def ? 6 : -6)).clamp(38, 84),
      energia: 98,
      moral: 84,
      contratoEpocas: 3,
      salarioJogo: 25,
      titular: false,
    );

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(plantel: [...t.plantel, youth]);
    }).toList();

    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        jovemPromovidoEstaEpoca: true,
        relacaoAdeptos: state.relacaoAdeptos + 6,
        relacaoDirecao: state.relacaoDirecao + 5,
        equipas: updatedTeams,
        manchetes: [
          'Academia: $nome (${youth.idade} anos, OVR ${youth.overall}) sobe aos seniores do ${state.userTeam.nome}!',
          ...state.manchetes.take(7),
        ],
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Jovem da Formação Promovido',
            detalhe: '$nome (${pos.label}, ${youth.idade} anos, OVR ${youth.overall}).',
          ),
          ...state.historico.take(119),
        ],
      ),
      'Jovem $nome (${pos.shortLabel}, OVR ${youth.overall}) promovido aos seniores!'
    );
  }

  CareerState applyPressConference({
    required CareerState state,
    required String headline,
    required int deltaDirecao,
    required int deltaBalneario,
    required int deltaAdeptos,
  }) {
    return state.copyWith(
      relacaoDirecao: state.relacaoDirecao + deltaDirecao,
      relacaoBalneario: state.relacaoBalneario + deltaBalneario,
      relacaoAdeptos: state.relacaoAdeptos + deltaAdeptos,
      manchetes: [headline, ...state.manchetes.take(7)],
    );
  }

  bool isDerbyMatch(CareerState state, Fixture fixture) {
    if (state.rivalId != null &&
        (fixture.homeTeamId == state.rivalId ||
            fixture.awayTeamId == state.rivalId)) {
      return true;
    }
    final table = state.tabelaClassificativa;
    final hIdx = table.indexWhere((t) => t.id == fixture.homeTeamId);
    final aIdx = table.indexWhere((t) => t.id == fixture.awayTeamId);
    return (hIdx - aIdx).abs() <= 1 && state.jornadaAtual >= 3;
  }

  /// Jornadas em que entram as 6 eliminatórias da Taça Distrital
  /// (1.ª Elim., 2.ª Elim., Oitavos, Quartos, Meias-Finais e Final).
  static List<int> cupTriggerRounds(int totalJornadas) {
    final total = totalJornadas < 12 ? 12 : totalJornadas;
    final raw = <int>[
      (total * 0.14).round().clamp(2, total - 5),
      (total * 0.28).round().clamp(3, total - 4),
      (total * 0.44).round().clamp(5, total - 3),
      (total * 0.60).round().clamp(7, total - 2),
      (total * 0.76).round().clamp(9, total - 1),
      (total * 0.90).round().clamp(11, total),
    ];
    // Garantir estritamente crescentes e únicos
    final result = <int>[];
    for (final r in raw) {
      final adjusted = result.isEmpty ? r : (r <= result.last ? result.last + 1 : r);
      result.add(adjusted.clamp(2, total));
    }
    return result;
  }

  /// Sorteia adversário da Taça Distrital dentro da mesma Associação de Futebol
  /// (mistura equipas de várias divisões da AF; força sobe nas fases avançadas).
  (String id, String nome, int strength) _drawCupOpponent(
    CareerState state,
    int nextFaseIndex,
  ) {
    final af = PortugalAfsData.findAssociation(state.associacaoId);
    final candidates = <(String, String, int)>[];

    // Recolher clubes de todas as divisões da mesma AF (com força ajustada à divisão)
    for (int dIdx = 0; dIdx < af.divisoes.length; dIdx++) {
      final div = af.divisoes[dIdx];
      // Nas primeiras 2 eliminatórias entra muita malta de divisões inferiores;
      // a partir dos Quartos predominam os clubes mais fortes da AF
      if (nextFaseIndex >= 3 && dIdx > 1 && af.divisoes.length > 2) continue;
      final divBaseStrength = (72 - dIdx * 6).clamp(50, 76);
      for (final s in div.series) {
        for (final c in s.clubes) {
          if (c.id == state.userTeamId) continue;
          final str = (divBaseStrength + nextFaseIndex * 2 + _rng.nextInt(5) - 2)
              .clamp(48, 84);
          candidates.add((c.id, c.nome, str));
        }
      }
    }

    if (candidates.isNotEmpty) {
      candidates.shuffle(_rng);
      return candidates.first;
    }

    final others =
        state.equipas.where((t) => t.id != state.userTeamId).toList()
          ..shuffle(_rng);
    final fallback = others.isNotEmpty ? others.first : state.userTeam;
    return (
      fallback.id,
      fallback.nome,
      (fallback.forcaBase + nextFaseIndex * 2).clamp(50, 84),
    );
  }

  /// Escolhe marcador realista por posição: AVA (~65%), MED (~27%), DEF (~8%, bolas paradas), GR (0%).
  Player? _pickWeightedScorer(List<Player> pool) {
    final eligible = pool.where((p) => p.posicao != PlayerPosition.gr).toList();
    if (eligible.isEmpty) return null;
    int totalWeight = 0;
    final weights = <int>[];
    for (final p in eligible) {
      final posWeight = switch (p.posicao) {
        PlayerPosition.ava => 65,
        PlayerPosition.med => 27,
        PlayerPosition.def => 8,
        PlayerPosition.gr => 0,
      };
      final w = (posWeight * (0.6 + p.remate / 100.0)).round().clamp(1, 200);
      weights.add(w);
      totalWeight += w;
    }
    var roll = _rng.nextInt(totalWeight);
    for (int i = 0; i < eligible.length; i++) {
      roll -= weights[i];
      if (roll < 0) return eligible[i];
    }
    return eligible.first;
  }

  /// Escolhe assistente realista por posição: MED (~58%), AVA (~27%), DEF (~15%), GR (0%).
  Player? _pickWeightedAssister(List<Player> pool, {String? excludeId}) {
    final eligible = pool
        .where((p) => p.posicao != PlayerPosition.gr && p.id != excludeId)
        .toList();
    if (eligible.isEmpty) return null;
    int totalWeight = 0;
    final weights = <int>[];
    for (final p in eligible) {
      final posWeight = switch (p.posicao) {
        PlayerPosition.med => 58,
        PlayerPosition.ava => 27,
        PlayerPosition.def => 15,
        PlayerPosition.gr => 0,
      };
      final w = (posWeight * (0.6 + p.passe / 100.0)).round().clamp(1, 200);
      weights.add(w);
      totalWeight += w;
    }
    var roll = _rng.nextInt(totalWeight);
    for (int i = 0; i < eligible.length; i++) {
      roll -= weights[i];
      if (roll < 0) return eligible[i];
    }
    return eligible.first;
  }

  /// Cortes realistas por posição num jogo: DEF (3-6), MED (1-4), AVA (0-1), GR (0).
  int _simulateTacklesForPosition(PlayerPosition pos) {
    switch (pos) {
      case PlayerPosition.def:
        return 3 + _rng.nextInt(4); // 3..6
      case PlayerPosition.med:
        return 1 + _rng.nextInt(4); // 1..4
      case PlayerPosition.ava:
        return _rng.nextDouble() < 0.35 ? 1 : 0;
      case PlayerPosition.gr:
        return 0;
    }
  }

  MatchSummaryResult finalizeRound({
    required CareerState state,
    required Fixture userFixture,
    required int homeGoals,
    required int awayGoals,
    required int userPlayerGoals,
    required int userPlayerAssists,
    int userPlayerTackles = 0,
    required double matchRating,
    Set<String> yellowCardPlayerIds = const {},
    Set<String> redCardPlayerIds = const {},
    Map<String, int> finalPitchEnergies = const {},
    Set<String> playedPlayerIds = const {},
  }) {
    final isHome = userFixture.homeTeamId == state.userTeamId;
    final userGoals = isHome ? homeGoals : awayGoals;
    final oppGoals = isHome ? awayGoals : homeGoals;
    final won = userGoals > oppGoals;
    final drew = userGoals == oppGoals;

    // Atualizar todos os jogos da jornada atual
    final updatedFixtures = state.calendario.map((f) {
      if (f.jornada != state.jornadaAtual) return f;
      if (f.homeTeamId == userFixture.homeTeamId &&
          f.awayTeamId == userFixture.awayTeamId) {
        return f.copyWith(
          homeGoals: homeGoals,
          awayGoals: awayGoals,
          played: true,
        );
      }
      // Simular jogos das outras equipas
      final homeTeam = state.teamById(f.homeTeamId);
      final awayTeam = state.teamById(f.awayTeamId);
      final diff = (homeTeam.forcaEfetiva + 3) - awayTeam.forcaEfetiva;
      final hGoals = _simulateGoals(diff);
      final aGoals = _simulateGoals(-diff);
      return f.copyWith(homeGoals: hGoals, awayGoals: aGoals, played: true);
    }).toList();

    // Recalcular tabela e aplicar fadiga, lesões e suspensões reais
    String? lesaoNoticia;
    String? suspensaoNoticia;
    final roundFixtures =
        updatedFixtures.where((f) => f.jornada == state.jornadaAtual).toList();

    final updatedTeams = state.equipas.map((team) {
      Fixture? match;
      for (final f in roundFixtures) {
        if (f.homeTeamId == team.id || f.awayTeamId == team.id) {
          match = f;
          break;
        }
      }
      if (match == null) return team;

      final tIsHome = match.homeTeamId == team.id;
      final gm = tIsHome ? (match.homeGoals ?? 0) : (match.awayGoals ?? 0);
      final gs = tIsHome ? (match.awayGoals ?? 0) : (match.homeGoals ?? 0);
      final v = gm > gs ? 1 : 0;
      final e = gm == gs ? 1 : 0;
      final d = gm < gs ? 1 : 0;

      List<Player> updatedSquad = team.plantel;
      if (team.id == state.userTeamId) {
        updatedSquad = team.plantel.map((p) {
          if (p.estaLesionado || p.estaSuspenso) {
            return p.copyWith(
              lesaoJornadas: p.estaLesionado ? p.lesaoJornadas - 1 : 0,
              suspensoJornadas: p.estaSuspenso ? p.suspensoJornadas - 1 : 0,
              energia: p.energia + 14,
            );
          }

          final participated = playedPlayerIds.isEmpty
              ? p.titular
              : playedPlayerIds.contains(p.id);
          final energyLoss =
              state.efeitosAtivos.contains('staff_fisico') ? 9 : 13;
          final nextEnergy = finalPitchEnergies.containsKey(p.id)
              ? finalPitchEnergies[p.id]!
              : (participated ? p.energia - energyLoss : p.energia + 14);

          final homePitch = state.teamById(userFixture.homeTeamId).pitchType;
          int newInjury = 0;
          final baseInjuryRate =
              state.efeitosAtivos.contains('staff_fisico') ? 0.11 : 0.22;
          final injuryRate =
              (baseInjuryRate * homePitch.injuryMultiplier).clamp(0.05, 0.55);
          final energyThreshold = homePitch.isPelado ? 52 : 38;
          if (participated &&
              nextEnergy < energyThreshold &&
              _rng.nextDouble() < injuryRate &&
              lesaoNoticia == null) {
            newInjury = 2;
            lesaoNoticia = homePitch.isPelado
                ? '${p.nome} lesionou-se no ${homePitch.label.toLowerCase()} (2 jornadas).'
                : '${p.nome} lesionou-se por excesso de fadiga (2 jornadas).';
          }

          final isUserP = p.id == state.userPlayerId;
          final gotYellow = yellowCardPlayerIds.contains(p.id) ? 1 : 0;
          final gotRed = redCardPlayerIds.contains(p.id) ? 1 : 0;
          final totalYellows = p.amarelos + gotYellow;
          int newSusp = 0;
          if (gotRed > 0) {
            newSusp = 1;
            suspensaoNoticia ??=
                '${p.nome} cumpre 1 jornada de suspensão por cartão vermelho.';
          } else if (gotYellow > 0 && totalYellows % 5 == 0) {
            newSusp = 1;
            suspensaoNoticia ??=
                '${p.nome} atingiu $totalYellows amarelos e está suspenso 1 jornada.';
          }

          final simTackles = !participated
              ? 0
              : (isUserP
                  ? userPlayerTackles
                  : _simulateTacklesForPosition(p.posicao));

          return p.copyWith(
            energia: nextEnergy,
            moral: p.moral + (won ? 5 : (drew ? 1 : -5)),
            jogos: participated ? p.jogos + 1 : p.jogos,
            golos: p.golos + (isUserP ? userPlayerGoals : 0),
            assistencias: p.assistencias + (isUserP ? userPlayerAssists : 0),
            cortes: p.cortes + simTackles,
            amarelos: totalYellows,
            vermelhos: p.vermelhos + gotRed,
            lesaoJornadas: newInjury,
            suspensoJornadas: newSusp,
            titular: (newInjury > 0 || newSusp > 0) ? false : p.titular,
          );
        }).toList();

        // Distribuir golos e assistências restantes da equipa do utilizador com pesos realistas por posição
        // (AVA marca mais, MED assiste mais, DEF raramente marca)
        int extraGoals = (gm - userPlayerGoals).clamp(0, 10);
        if (extraGoals > 0) {
          final startersPool = updatedSquad
              .where((p) => p.titular && p.id != state.userPlayerId)
              .toList();
          if (startersPool.isNotEmpty) {
            final goalMap = <String, int>{};
            final assistMap = <String, int>{};
            int remainingUserAssists = userPlayerAssists;
            for (int g = 0; g < extraGoals; g++) {
              final scorer = _pickWeightedScorer(startersPool);
              if (scorer != null) {
                goalMap[scorer.id] = (goalMap[scorer.id] ?? 0) + 1;
                if (remainingUserAssists > 0) {
                  remainingUserAssists--;
                } else if (_rng.nextDouble() < 0.78) {
                  final assister =
                      _pickWeightedAssister(startersPool, excludeId: scorer.id);
                  if (assister != null) {
                    assistMap[assister.id] = (assistMap[assister.id] ?? 0) + 1;
                  }
                }
              }
            }
            updatedSquad = updatedSquad
                .map((p) {
                  final addG = goalMap[p.id] ?? 0;
                  final addA = assistMap[p.id] ?? 0;
                  if (addG == 0 && addA == 0) return p;
                  return p.copyWith(
                    golos: p.golos + addG,
                    assistencias: p.assistencias + addA,
                  );
                })
                .toList();
          }
        }
      } else if (updatedSquad.isNotEmpty) {
        // Simular marcadores, assistências e cortes das outras equipas com realismo por posição
        final goalMap = <String, int>{};
        final assistMap = <String, int>{};
        if (gm > 0) {
          for (int g = 0; g < gm; g++) {
            final scorer = _pickWeightedScorer(updatedSquad);
            if (scorer != null) {
              goalMap[scorer.id] = (goalMap[scorer.id] ?? 0) + 1;
              if (_rng.nextDouble() < 0.75) {
                final assister =
                    _pickWeightedAssister(updatedSquad, excludeId: scorer.id);
                if (assister != null) {
                  assistMap[assister.id] = (assistMap[assister.id] ?? 0) + 1;
                }
              }
            }
          }
        }
        updatedSquad = updatedSquad.map((p) {
          final addG = goalMap[p.id] ?? 0;
          final addA = assistMap[p.id] ?? 0;
          final addC = p.titular ? _simulateTacklesForPosition(p.posicao) : 0;
          if (addG == 0 && addA == 0 && addC == 0) return p;
          return p.copyWith(
            golos: p.golos + addG,
            assistencias: p.assistencias + addA,
            cortes: p.cortes + addC,
            jogos: p.titular ? p.jogos + 1 : p.jogos,
          );
        }).toList();
      }

      return team.copyWith(
        jogos: team.jogos + 1,
        vitorias: team.vitorias + v,
        empates: team.empates + e,
        derrotas: team.derrotas + d,
        golosMarcados: team.golosMarcados + gm,
        golosSofridos: team.golosSofridos + gs,
        plantel: updatedSquad,
      );
    }).toList();

    // Finanças coerentes e discriminadas por modo (Treinador = Cofre do Clube; Jogador = Saldo Pessoal)
    final derby = isDerbyMatch(state, userFixture);
    final detalhesFinanceiros = <String>[];
    final loanPayment = state.dividaBanco > 0
        ? state.prestacaoJornada.clamp(0, state.dividaBanco)
        : 0;
    final nextDivida = (state.dividaBanco - loanPayment).clamp(0, 99999);
    int receitasBrutas = 0;

    int livingCost = 0;
    int workNetDelta = 0;
    int clubFixedCost = 0;
    if (state.mode == GameMode.treinador) {
      final ticketMult = state.precoBilhete == 3
          ? 0.72
          : (state.precoBilhete == 8 ? 1.45 : 1.0);
      final bilheteiraBase = isHome
          ? (((120 + (state.relacaoAdeptos * 3)) * ticketMult).round() +
              (state.nivelBancada - 1) * 45)
          : 0;
      final bilheteiraFinal = derby ? bilheteiraBase * 2 : bilheteiraBase;
      if (bilheteiraFinal > 0) {
        receitasBrutas += bilheteiraFinal;
        detalhesFinanceiros.add(
            'Bilheteira${derby ? " (Dérbi 2x)" : ""}: +€$bilheteiraFinal');
      }

      // Retorno moderado do Bar/Sede em jogos em casa (equilibrado com manutenção)
      final barIncome = isHome
          ? (state.nivelBar == 1 ? 0 : (state.nivelBar == 2 ? 95 : 190))
          : 0;
      if (barIncome > 0) {
        receitasBrutas += barIncome;
        detalhesFinanceiros.add('Bar / Sede do Clube: +€$barIncome');
      }

      final streamingBonus =
          (isHome && state.efeitosAtivos.contains('streaming_local')) ? 110 : 0;
      if (streamingBonus > 0) {
        receitasBrutas += streamingBonus;
        detalhesFinanceiros.add('Streaming Local: +€$streamingBonus');
      }

      final premioResultado = won ? 250 : (drew ? 100 : 25);
      receitasBrutas += premioResultado;
      detalhesFinanceiros.add('Prémio de Jogo: +€$premioResultado');

      final patrocinioValor = state.patrocinador?.valorPorJogo ?? 0;
      if (patrocinioValor > 0) {
        receitasBrutas += patrocinioValor;
        detalhesFinanceiros.add('Patrocinador: +€$patrocinioValor');
      }

      final fixed = clubFixedCostsPerRound(state);
      clubFixedCost = fixed.total;
      detalhesFinanceiros.add(
        'Manutenção Campo/Estruturas/Operação: -€$clubFixedCost',
      );
    } else {
      final isPayday = state.jornadaAtual % 4 == 0;
      final salarioMensal = state.userPlayer?.salarioJogo ?? 220;

      if (isPayday) {
        receitasBrutas += salarioMensal;
        detalhesFinanceiros.add('Salário Mensal Clube (4J): +€$salarioMensal');

        // Dinheiro do Trabalho e Custo de Vida ficam na Conta Trabalho (separados do Futebol!)
        final jobPay = switch (state.empregoAtual) {
          'cafe_parttime' => 360,
          'armazem' => 620,
          'personal_online' => 780,
          _ => 0,
        };
        final cafePay = state.bensPessoais.contains('cafe_vila') ? 260 : 0;
        final exp = playerMonthlyExpenses(state);
        workNetDelta = jobPay + cafePay - exp.total;
        final jobName = switch (state.empregoAtual) {
          'armazem' => 'Armazém',
          'personal_online' => 'Treino Online',
          'cafe_parttime' => 'Part-Time Café',
          _ => 'Sem Emprego',
        };
        detalhesFinanceiros.add(
          'Conta Trabalho ($jobName +€$jobPay${cafePay > 0 ? " + Café €260" : ""} • Custo de Vida -€${exp.total}): ${workNetDelta >= 0 ? "+€$workNetDelta" : "-€${workNetDelta.abs()}"}',
        );
      } else {
        final roundsLeft = 4 - (state.jornadaAtual % 4);
        detalhesFinanceiros.add(
          'Salário Mensal (€$salarioMensal) cai daqui a $roundsLeft jornada(s)',
        );
      }

      final premioResultado = won ? 50 : (drew ? 20 : 0);
      if (premioResultado > 0) {
        receitasBrutas += premioResultado;
        detalhesFinanceiros.add('Prémio de Jogo: +€$premioResultado');
      }

      final goalAssistBonus = (userPlayerGoals * 25) + (userPlayerAssists * 15);
      if (goalAssistBonus > 0) {
        receitasBrutas += goalAssistBonus;
        detalhesFinanceiros.add('Bónus Golos/Assistências: +€$goalAssistBonus');
      }

      final agentBonus = (state.nivelAgente - 1) * 20;
      if (agentBonus > 0) {
        receitasBrutas += agentBonus;
        detalhesFinanceiros.add('Bónus Agente: +€$agentBonus');
      }

      final patrocinioValor = (state.patrocinador?.valorPorJogo ?? 0) ~/ 3;
      if (patrocinioValor > 0) {
        receitasBrutas += patrocinioValor;
        detalhesFinanceiros.add('Patrocínio Pessoal: +€$patrocinioValor');
      }

      if (state.efeitosAtivos.contains('patrocinio_redes')) {
        receitasBrutas += 35;
        detalhesFinanceiros.add('Parceria Redes Sociais: +€35');
      }
    }

    // Resolver "O Bicho" (prémio de jogo prometido para dérbi/jogo grande)
    int bichoCost = 0;
    int bichoLockerDelta = 0;
    if (state.bichoPrometido != null && state.mode == GameMode.treinador) {
      final isCashBicho = state.bichoPrometido == 'dinheiro';
      final needed = isCashBicho ? 250 : 140;
      if (won) {
        if (state.dinheiro + receitasBrutas - loanPayment >= needed) {
          bichoCost = needed;
          bichoLockerDelta = isCashBicho ? 10 : 8;
          detalhesFinanceiros.add(
            isCashBicho
                ? 'O Bicho pago ao plantel: -€$needed'
                : 'Jantar de Equipa prometido: -€$needed',
          );
        } else {
          bichoLockerDelta = isCashBicho ? -15 : -12;
          detalhesFinanceiros.add(
            'Promessa do Bicho falhada por falta de saldo! (-${bichoLockerDelta.abs()} Balneário)',
          );
        }
      } else {
        bichoLockerDelta = isCashBicho ? -7 : -4;
      }
    }

    if (loanPayment > 0) {
      detalhesFinanceiros.add('Prestação Bancária: -€$loanPayment');
    }

    int emergencyAid = 0;
    int emergencyBoardPenalty = 0;
    final projectedCash = state.dinheiro +
        receitasBrutas -
        loanPayment -
        livingCost -
        clubFixedCost -
        bichoCost;
    if (state.mode == GameMode.treinador && projectedCash < -400) {
      emergencyAid = 450;
      emergencyBoardPenalty = -6;
      detalhesFinanceiros.add(
        'Apoio de Emergência (Sócios/Junta): +€$emergencyAid',
      );
    }

    final receitasTotais = receitasBrutas +
        emergencyAid -
        loanPayment -
        livingCost -
        clubFixedCost -
        bichoCost;

    final ratingBonus = ((matchRating - 6.5) * 2).round();
    final deltaDirecao =
        (won ? 6 : (drew ? 1 : -7)) + (ratingBonus ~/ 2) + emergencyBoardPenalty;
    final deltaBalneario =
        (won ? 5 : (drew ? 1 : -5)) + (userPlayerAssists * 2) + bichoLockerDelta;
    final ticketFanDelta = isHome && state.mode == GameMode.treinador
        ? (state.precoBilhete == 3 ? 3 : (state.precoBilhete == 8 ? -3 : 0))
        : 0;
    final baseAdeptos =
        (won ? 7 : (drew ? 0 : -6)) + (userPlayerGoals * 2) + ticketFanDelta;
    final deltaAdeptos = derby ? (baseAdeptos * 1.5).round() : baseAdeptos;

    final seasonFinished = state.jornadaAtual >= state.totalJornadas;
    final nextJornada =
        seasonFinished ? state.jornadaAtual : state.jornadaAtual + 1;

    // Verificar se há dilema agendado (consequência diferida!) para a próxima jornada
    final triggerScheduled = state.eventoAgendadoId != null &&
        state.eventoAgendadoJornada != null &&
        nextJornada >= state.eventoAgendadoJornada!;
    final dilemmaContextState = state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + receitasTotais,
      equipas: updatedTeams,
      calendario: updatedFixtures,
    );
    final nextDilemmaId = triggerScheduled
        ? state.eventoAgendadoId!
        : DilemmaEngine.pickNextDilemma(
            dilemmaContextState,
            _rng,
            excludeId: state.dilemaAtualId,
          ).id;

    final nextForma = [
      won ? 'V' : (drew ? 'E' : 'D'),
      ...state.formaRecente.take(4),
    ];
    final jobEnergyDelta = state.mode == GameMode.jogador
        ? switch (state.empregoAtual) {
            'sem_emprego' => 8,
            'cafe_parttime' => -6,
            'armazem' => -13,
            'personal_online' => -4,
            _ => 0,
          }
        : 0;
    final hasPulmao = state.habilidadesJogador.contains('pulmao_aco');
    final baseEnergyCost = state.efeitosAtivos.contains('staff_fisico')
        ? (hasPulmao ? 5 : 9)
        : (hasPulmao ? 7 : 12);

    var provisionalState = state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + receitasTotais,
      dinheiroTrabalho: state.dinheiroTrabalho + workNetDelta,
      dividaBanco: nextDivida,
      prestacaoJornada: nextDivida == 0 ? 0 : state.prestacaoJornada,
      premioJogoAtivo: false,
      formaRecente: nextForma,
      carreiraJogos: state.carreiraJogos + 1,
      carreiraVitorias: state.carreiraVitorias + (won ? 1 : 0),
      carreiraEmpates: state.carreiraEmpates + (drew ? 1 : 0),
      carreiraDerrotas: state.carreiraDerrotas + (!won && !drew ? 1 : 0),
      carreiraGolosJogador: state.carreiraGolosJogador + userPlayerGoals,
      carreiraAssistenciasJogador:
          state.carreiraAssistenciasJogador + userPlayerAssists,
      carreiraCortesJogador: state.carreiraCortesJogador + userPlayerTackles,
      relacaoDirecao: state.relacaoDirecao + deltaDirecao,
      relacaoBalneario: state.relacaoBalneario + deltaBalneario,
      relacaoAdeptos: state.relacaoAdeptos + deltaAdeptos,
      relacaoVidaPessoal: state.mode == GameMode.jogador
          ? state.relacaoVidaPessoal - 3 + (won ? 2 : 0)
          : state.relacaoVidaPessoal,
      reputacao: state.reputacao + (won ? 3 : (drew ? 0 : -2)),
      energiaPessoal:
          state.energiaPessoal - baseEnergyCost + jobEnergyDelta,
      moralGeral: state.moralGeral + (won ? 6 : (drew ? 1 : -6)),
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
      espiouEstaSemana: false,
      clearRelatorioAdversario: true,
      dilemaAtualId: nextDilemmaId,
      clearEventoAgendado: triggerScheduled,
      bonusProximoJogo: 0,
      equipas: updatedTeams,
      calendario: updatedFixtures,
      epocaTerminada: seasonFinished,
    );

    // Avaliar Promessa à Direção / Meta Pessoal (por posição) no fim da época
    if (seasonFinished && provisionalState.promessaEpoca != null) {
      final pos = provisionalState.posicaoAtual;
      final p = provisionalState.promessaEpoca!;
      final up = provisionalState.userPlayer;
      final playerPos = up?.posicao ?? PlayerPosition.ava;
      final goals = up?.golos ?? 0;
      final assists = up?.assistencias ?? 0;
      final ga = goals + assists;
      final apps = up?.jogos ?? 0;
      final safePos = pos <= provisionalState.equipas.length - 2;
      final defRank = (List<Team>.from(provisionalState.equipas)
            ..sort((a, b) => a.golosSofridos.compareTo(b.golosSofridos)))
          .indexWhere((t) => t.id == provisionalState.userTeamId) +
          1;
      final avgConceded = provisionalState.userTeam.jogos > 0
          ? provisionalState.userTeam.golosSofridos /
              provisionalState.userTeam.jogos
          : 2.0;

      bool playerKept = false;
      if (state.mode == GameMode.jogador) {
        switch (playerPos) {
          case PlayerPosition.gr:
            playerKept = (p == 'meta_estrela' &&
                    (defRank <= 3 || avgConceded <= 1.0)) ||
                (p == 'meta_titular' && apps >= 14 && avgConceded <= 1.35) ||
                (p == 'meta_equipa' && apps >= 10 && safePos);
            break;
          case PlayerPosition.def:
            playerKept = (p == 'meta_estrela' && defRank <= 3 && ga >= 3) ||
                (p == 'meta_titular' &&
                    apps >= 14 &&
                    pos <= (provisionalState.equipas.length / 2).ceil()) ||
                (p == 'meta_equipa' && apps >= 10 && safePos);
            break;
          case PlayerPosition.med:
            playerKept = (p == 'meta_estrela' && ga >= 8 && assists >= 4) ||
                (p == 'meta_titular' && (ga >= 5 || (apps >= 15 && pos <= 6))) ||
                (p == 'meta_equipa' && apps >= 10 && safePos);
            break;
          case PlayerPosition.ava:
            playerKept = (p == 'meta_estrela' && (ga >= 12 || goals >= 10)) ||
                (p == 'meta_titular' && ga >= 6) ||
                (p == 'meta_equipa' && goals >= 3 && apps >= 10 && safePos);
            break;
        }
      }

      final kept = playerKept ||
          (p == 'titulo' && pos == 1) ||
          (p == 'subida' && pos <= 3) ||
          (p == 'manutencao' && safePos);
      final isPlayer = state.mode == GameMode.jogador;
      provisionalState = provisionalState.copyWith(
        dinheiro: provisionalState.dinheiro + (kept ? (isPlayer ? 400 : 500) : 0),
        relacaoDirecao: provisionalState.relacaoDirecao +
            (kept ? (isPlayer ? 15 : 18) : (isPlayer ? -15 : -22)),
        reputacao: provisionalState.reputacao + (kept ? 12 : (isPlayer ? -6 : -8)),
        manchetes: [
          kept
              ? 'Meta cumprida! A Direção premiou ${state.managerOrPlayerName} com €${isPlayer ? 400 : 500} e +12 Reputação.'
              : 'Meta falhada: a Direção ficou desiludida com o desfecho da época.',
          ...provisionalState.manchetes.take(7),
        ],
      );
    }

    // Verificar bónus do patrocinador no fim da época
    String? bonusPatrocinador;
    if (seasonFinished && provisionalState.patrocinador != null) {
      final sp = provisionalState.patrocinador!;
      if (provisionalState.posicaoAtual <= sp.posicaoAlvo) {
        provisionalState = provisionalState.copyWith(
          dinheiro: provisionalState.dinheiro + sp.bonusObjetivo,
        );
        bonusPatrocinador =
            'Objetivo cumprido! ${sp.nome} pagou bónus de €${sp.bonusObjetivo}.';
      }
    }

    // Verificar despedimento (Treinador) se relação direção cair abaixo de 15
    final despedido = state.mode == GameMode.treinador &&
        provisionalState.relacaoDirecao <= 12 &&
        !seasonFinished;

    final oppTeam = state.teamById(
      isHome ? userFixture.awayTeamId : userFixture.homeTeamId,
    );
    final resultTag = won ? 'Vitória' : (drew ? 'Empate' : 'Derrota');

    // Ativar eliminatória da Taça Distrital ao longo das 6 fases da época
    CupRoundState? nextCup = provisionalState.tacaDistrital;
    final cupRounds = cupTriggerRounds(provisionalState.totalJornadas);
    if (nextCup != null &&
        !nextCup.eliminado &&
        !nextCup.campeaoTaca &&
        !seasonFinished &&
        cupRounds.contains(nextJornada)) {
      nextCup = nextCup.copyWith(eliminatoriaPendente: true);
    }

    // Gerar propostas de transferência para o Modo Jogador apenas depois de provar valor (J8+, Rep 42+)
    // e apenas com janela de inscrições aberta (até 31 de Janeiro) ou no fim da época
    var nextOffers = provisionalState.propostasTransferencia;
    final windowOpenForNext =
        nextJornada <= registrationDeadlineRound(provisionalState);
    if (!windowOpenForNext && !seasonFinished) {
      nextOffers = const [];
    } else if (state.mode == GameMode.jogador &&
        nextJornada >= 8 &&
        provisionalState.reputacao >= 42 &&
        (provisionalState.userPlayer?.jogos ?? 0) >= 6 &&
        (seasonFinished ||
            nextJornada % (state.nivelAgente >= 2 ? 5 : 6) == 0 ||
            matchRating >= 8.3)) {
      final others = provisionalState.equipas
          .where((t) => t.id != state.userTeamId)
          .toList()
        ..shuffle(_rng);
      if (others.isNotEmpty) {
        final buyer = others.first;
        final agentMult = 1.0 + (state.nivelAgente - 1) * 0.25;
        nextOffers = [
          PlayerTransferOffer(
            toTeamId: buyer.id,
            toTeamName: buyer.nome,
            divisaoNome: state.divisao,
            premioAssinatura:
                ((260 + _rng.nextInt(320)) * agentMult).round(),
            salarioPorJogo: ((260 + _rng.nextInt(180)) * agentMult).round(),
          ),
        ];
      }
    }

    // Gerar convites de outros clubes para o Treinador apenas a partir da J8 com Reputação 48+
    var nextManagerOffers = provisionalState.propostasTreinador;
    if (state.mode == GameMode.treinador &&
        !seasonFinished &&
        nextJornada >= 8 &&
        provisionalState.reputacao >= 48 &&
        (nextJornada % 6 == 0 || (won && provisionalState.reputacao >= 65))) {
      final af = PortugalAfsData.findAssociation(state.associacaoId);
      final currentDivIdx =
          af.divisoes.indexWhere((d) => d.id == state.divisaoId);
      final targetDivIdx = (provisionalState.reputacao >= 58 && currentDivIdx > 0)
          ? currentDivIdx - 1
          : (currentDivIdx >= 0 ? currentDivIdx : 0);
      final targetDiv = af.divisoes[targetDivIdx];
      final targetSeries = targetDiv.series.first;
      final candidates = targetSeries.clubes
          .where((c) => c.id != state.userTeamId)
          .toList()
        ..shuffle(_rng);
      if (candidates.isNotEmpty) {
        final club = candidates.first;
        nextManagerOffers = [
          ManagerJobOffer(
            toTeamId: club.id,
            toTeamName: club.nome,
            divisaoId: targetDiv.id,
            divisaoNome: targetDiv.nome,
            serieId: targetSeries.id,
            serieNome: targetSeries.nome,
            orcamentoInicial: 1800 + (provisionalState.reputacao * 20),
          ),
        ];
      }
    }

    // Prémios de fim de época, Sala de Troféus e Arquivo de Épocas
    var nextTrofeus = List<TrophyRecord>.from(provisionalState.trofeus);
    var nextSeasonHistory =
        List<SeasonHistoryRecord>.from(provisionalState.historicoEpocas);
    if (seasonFinished) {
      final finalPos = provisionalState.posicaoAtual;
      final finalTeam = provisionalState.userTeam;
      final finalUserP = provisionalState.userPlayer;
      String desfecho;
      if (finalPos == 1) {
        desfecho = 'Campeão';
        nextTrofeus.insert(
          0,
          TrophyRecord(
            epoca: state.epoca,
            titulo: 'Campeão • ${state.divisao}',
            detalhe: '${state.userTeam.nome} (${state.associacaoNome})',
          ),
        );
      } else if (finalPos == 2) {
        desfecho = 'Subida de Divisão';
        nextTrofeus.insert(
          0,
          TrophyRecord(
            epoca: state.epoca,
            titulo: 'Subida de Divisão',
            detalhe: '2.º lugar na ${state.divisao} (${state.associacaoNome})',
          ),
        );
      } else if (finalPos >= provisionalState.equipas.length - 1) {
        desfecho = 'Descida';
      } else {
        desfecho = 'Manutenção';
      }

      nextSeasonHistory.insert(
        0,
        SeasonHistoryRecord(
          epoca: state.epoca,
          clubeNome: finalTeam.nome,
          associacaoNome: state.associacaoNome,
          divisao: state.divisao,
          posicaoFinal: finalPos,
          totalEquipas: provisionalState.equipas.length,
          pontos: finalTeam.pontos,
          vitorias: finalTeam.vitorias,
          empates: finalTeam.empates,
          derrotas: finalTeam.derrotas,
          golosMarcados: finalTeam.golosMarcados,
          golosSofridos: finalTeam.golosSofridos,
          desfecho: desfecho,
          golosJogador: finalUserP?.golos ?? 0,
          assistenciasJogador: finalUserP?.assistencias ?? 0,
          jogosJogador: finalUserP?.jogos ?? 0,
          reputacaoFinal: provisionalState.reputacao,
        ),
      );

      // Verificar Bota de Ouro
      Player? topScorer;
      String topScorerTeamId = '';
      for (final t in provisionalState.equipas) {
        for (final p in t.plantel) {
          if (topScorer == null || p.golos > topScorer.golos) {
            topScorer = p;
            topScorerTeamId = t.id;
          }
        }
      }
      if (topScorer != null &&
          topScorer.golos > 0 &&
          topScorerTeamId == state.userTeamId) {
        nextTrofeus.insert(
          0,
          TrophyRecord(
            epoca: state.epoca,
            titulo: 'Melhor Marcador (${topScorer.golos} golos)',
            detalhe: '${topScorer.nome} • ${state.divisao}',
          ),
        );
      }
    }

    final cashFmt = receitasTotais >= 0
        ? '+€$receitasTotais'
        : '-€${receitasTotais.abs()}';

    // Registar posição atual no gráfico de evolução da época
    final nextPosHistory = [
      ...provisionalState.historicoPosicoes,
      provisionalState.posicaoAtual,
    ];

    // Gerar pedido individual de jogador (Modo Treinador) a cada 3 jornadas
    String? nextReqId = provisionalState.pedidoJogadorId;
    String? nextReqText = provisionalState.pedidoJogadorTexto;
    if (state.mode == GameMode.treinador &&
        !seasonFinished &&
        nextReqId == null &&
        nextJornada % 3 == 0) {
      final benchPlayers = provisionalState.userTeam.plantel
          .where((p) => !p.titular && !p.estaIndisponivel)
          .toList()
        ..sort((a, b) => b.overall.compareTo(a.overall));
      if (benchPlayers.isNotEmpty) {
        final p = benchPlayers.first;
        nextReqId = p.id;
        nextReqText =
            '${p.nome} (${p.posicao.shortLabel}, OVR ${p.overall}) pediu para falar contigo: "Mister, sinto-me em forma e mereço minutos no onze!"';
      }
    }

    // Gerar Fator "Vida Amadora" (Modo Treinador) para a próxima jornada
    String? nextAmateurAlert;
    var postRoundEquipas = provisionalState.equipas;
    if (state.mode == GameMode.treinador &&
        !seasonFinished &&
        (nextJornada % 2 == 0 || _rng.nextDouble() < 0.45)) {
      final avail = provisionalState.userTeam.plantel
          .where((p) => !p.estaIndisponivel)
          .toList();
      if (avail.isNotEmpty) {
        final target = avail[_rng.nextInt(avail.length)];
        final kind = _rng.nextInt(3);
        postRoundEquipas = provisionalState.equipas.map((t) {
          if (t.id != state.userTeamId) return t;
          return t.copyWith(
            plantel: t.plantel.map((p) {
              if (p.id != target.id) return p;
              if (kind == 0) {
                nextAmateurAlert =
                    '${p.nome} falhou o treino de quinta-feira por turno na fábrica (-14 Energia).';
                return p.copyWith(energia: p.energia - 14);
              } else if (kind == 1) {
                nextAmateurAlert =
                    '${p.nome} trabalhou sábado à noite no restaurante e chega exausto ao domingo (-22 Energia).';
                return p.copyWith(energia: p.energia - 22);
              } else {
                nextAmateurAlert =
                    '${p.nome} tem turno extraordinário no trabalho e pediu dispensa esta jornada (indisponível 1J).';
                return p.copyWith(suspensoJornadas: 1, titular: false);
              }
            }).toList(),
          );
        }).toList();
      }
    }

    // Hall of Fame & Recordes da Carreira + Química do Onze + Convocatória Taça das Regiões
    final goalDiff = userGoals - oppGoals;
    final newBestDiff = (won && goalDiff > provisionalState.recordeMaiorGoleadaDiff)
        ? goalDiff
        : provisionalState.recordeMaiorGoleadaDiff;
    final newBestText = (won && goalDiff > provisionalState.recordeMaiorGoleadaDiff)
        ? '${state.userTeam.nome} $userGoals-$oppGoals ${oppTeam.nome} (Época ${state.epoca})'
        : provisionalState.recordeMaiorGoleadaTexto;
    final nextStreak = (!won && !drew) ? 0 : provisionalState.serieInvictaAtual + 1;
    final bestStreak = nextStreak > provisionalState.recordeSerieInvicta
        ? nextStreak
        : provisionalState.recordeSerieInvicta;
    final bestRating = matchRating > provisionalState.recordeMelhorNota
        ? matchRating
        : provisionalState.recordeMelhorNota;
    final nextQuimica =
        provisionalState.quimicaOnze + (won ? 3 : (drew ? 1 : -1));

    // Convocatória Seleção da Associação (Taça das Regiões) a meio da época
    bool nextTacaRegioes = provisionalState.tacaRegioesPendente;
    String? nextRegioesOpp = provisionalState.tacaRegioesAdversario;
    final midRound = (state.totalJornadas ~/ 2).clamp(4, 15);
    if (!seasonFinished &&
        !nextTacaRegioes &&
        nextJornada == midRound &&
        (provisionalState.reputacao >= 40 || provisionalState.posicaoAtual <= 4)) {
      const regioes = [
        'Seleção AF Porto',
        'Seleção AF Braga',
        'Seleção AF Lisboa',
        'Seleção AF Aveiro',
        'Seleção AF Coimbra',
        'Seleção AF Setúbal',
      ];
      final oppChoices = regioes
          .where((r) => !r.contains(state.associacaoNome))
          .toList();
      nextTacaRegioes = true;
      nextRegioesOpp = oppChoices[_rng.nextInt(oppChoices.length)];
    }

    // Avaliar conclusão do Modo Desafios no fim da época
    bool nextDesafioDone = provisionalState.desafioConcluido;
    if (seasonFinished && provisionalState.desafioAtivoId != null) {
      final pos = provisionalState.posicaoAtual;
      final cid = provisionalState.desafioAtivoId!;
      if (cid == 'missao_salvacao') {
        nextDesafioDone = pos <= provisionalState.equipas.length - 2;
      } else if (cid == 'missao_taca_zero') {
        nextDesafioDone = provisionalState.tacaDistrital?.campeaoTaca ?? false;
      } else if (cid == 'missao_matador') {
        nextDesafioDone = (provisionalState.userPlayer?.golos ?? 0) >= 5;
      } else if (cid == 'missao_sprint_titulo') {
        nextDesafioDone = pos == 1;
      }
    }

    provisionalState = provisionalState.copyWith(
      despedido: despedido,
      tacaDistrital: nextCup,
      trofeus: nextTrofeus,
      historicoEpocas: nextSeasonHistory,
      historicoPosicoes: nextPosHistory,
      equipas: postRoundEquipas,
      pedidoJogadorId: nextReqId,
      pedidoJogadorTexto: nextReqText,
      alertaVidaAmadora: nextAmateurAlert,
      clearAlertaVidaAmadora: nextAmateurAlert == null,
      clearBichoPrometido: true,
      acaoSemanaFeita: false,
      declaracaoPreJogo: 'humilde',
      quimicaOnze: nextQuimica,
      tacaRegioesPendente: nextTacaRegioes,
      tacaRegioesAdversario: nextRegioesOpp,
      recordeMaiorGoleadaDiff: newBestDiff,
      recordeMaiorGoleadaTexto: newBestText,
      serieInvictaAtual: nextStreak,
      recordeSerieInvicta: bestStreak,
      recordeMelhorNota: bestRating,
      desafioConcluido: nextDesafioDone,
      propostasTransferencia: nextOffers,
      propostasTreinador: nextManagerOffers,
      manchetes: [
        'J${state.jornadaAtual}: ${state.userTeam.nome} $userGoals-$oppGoals ${oppTeam.nome}${derby ? " (Dérbi quente!)" : ""}',
        ...provisionalState.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: '$resultTag $userGoals-$oppGoals vs ${oppTeam.nome}',
          detalhe: 'Nota ${matchRating.toStringAsFixed(1)} • Balanço $cashFmt.',
        ),
        ...provisionalState.historico.take(119),
      ],
    );

    provisionalState = evaluateAchievements(
      provisionalState,
      won: won,
      cleanSheet: oppGoals == 0,
      isDerby: derby,
      userGoals: userGoals,
    );

    return MatchSummaryResult(
      nextState: provisionalState,
      receitasTotais: receitasTotais,
      detalhesFinanceiros: detalhesFinanceiros,
      deltaDirecao: deltaDirecao,
      deltaBalneario: deltaBalneario,
      deltaAdeptos: deltaAdeptos,
      lesaoNoticia: lesaoNoticia,
      suspensaoNoticia: suspensaoNoticia,
      bonusPatrocinador: bonusPatrocinador,
    );
  }

  CareerState finalizeCupMatch({
    required CareerState state,
    required bool won,
    required int userGoals,
    required int oppGoals,
    required double matchRating,
    int userPlayerGoals = 0,
    int userPlayerAssists = 0,
    int userPlayerTackles = 0,
  }) {
    final cup = state.tacaDistrital;
    if (cup == null) return state;

    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    int premio = won
        ? (state.mode == GameMode.treinador ? 280 + cup.faseIndex * 70 : 140 + cup.faseIndex * 30)
        : (state.mode == GameMode.treinador ? 80 : 40);
    int repDelta = won ? 5 : -2;
    CupRoundState updatedCup;
    String logTitle;
    String logDetail;

    if (!won) {
      updatedCup = cup.copyWith(
        eliminatoriaPendente: false,
        eliminado: true,
      );
      logTitle = 'Eliminado na Taça (${cup.faseNome})';
      logDetail =
          'Derrota $userGoals-$oppGoals frente a ${cup.opponentTeamName}.';
    } else if (cup.isFinal) {
      premio = state.mode == GameMode.treinador ? 1250 : 550;
      repDelta = 14;
      updatedCup = cup.copyWith(
        eliminatoriaPendente: false,
        campeaoTaca: true,
      );
      nextTrofeus.insert(
        0,
        TrophyRecord(
          epoca: state.epoca,
          titulo: 'Vencedor da Taça Distrital',
          detalhe:
              '${state.userTeam.nome} (${state.associacaoNome}) • Final vs ${cup.opponentTeamName}',
        ),
      );
      logTitle = 'CAMPEÃO DA TAÇA DISTRITAL!';
      logDetail =
          'Vitória na Final sobre ${cup.opponentTeamName}! Prémio de €$premio.';
    } else {
      final nextFase = cup.faseIndex + 1;
      final (nextOppId, nextOppName, nextOppStr) =
          _drawCupOpponent(state, nextFase);
      updatedCup = CupRoundState(
        faseIndex: nextFase,
        opponentTeamId: nextOppId,
        opponentTeamName: nextOppName,
        opponentStrength: nextOppStr,
        isHome: nextFase >= CupRoundState.totalFases - 1 ? true : _rng.nextBool(),
        eliminatoriaPendente: false,
      );
      logTitle = 'Passagem na Taça (${cup.faseNome})';
      logDetail =
          'Vitória sobre ${cup.opponentTeamName}! Próximo adversário (${updatedCup.faseNome}): $nextOppName.';
    }

    final updatedTeams = (userPlayerGoals > 0 ||
            userPlayerAssists > 0 ||
            userPlayerTackles > 0)
        ? state.equipas.map((t) {
            if (t.id != state.userTeamId) return t;
            return t.copyWith(
              plantel: t.plantel.map((p) {
                if (p.id != state.userPlayerId) return p;
                return p.copyWith(
                  golos: p.golos + userPlayerGoals,
                  assistencias: p.assistencias + userPlayerAssists,
                  cortes: p.cortes + userPlayerTackles,
                  jogos: p.jogos + 1,
                );
              }).toList(),
            );
          }).toList()
        : state.equipas;

    // Se venceu a Taça Distrital, qualifica-se para a Taça de Portugal contra um clube da 1.ª Liga!
    final wonFinal = won && cup.isFinal;
    String? tpOpponent = state.tacaPortugalAdversario;
    int tpStrength = state.tacaPortugalForca;
    bool tpPending = state.tacaPortugalPendente;
    if (wonFinal) {
      final giant = NationalLeaguesData.tacaPortugalGiants[
          _rng.nextInt(NationalLeaguesData.tacaPortugalGiants.length)];
      tpOpponent = giant.$2;
      tpStrength = giant.$3;
      tpPending = true;
    }

    int cupBichoCost = 0;
    int cupBichoLocker = 0;
    if (state.bichoPrometido != null && state.mode == GameMode.treinador) {
      final isCash = state.bichoPrometido == 'dinheiro';
      final needed = isCash ? 250 : 140;
      if (won) {
        if (state.dinheiro + premio >= needed) {
          cupBichoCost = needed;
          cupBichoLocker = isCash ? 10 : 8;
        } else {
          cupBichoLocker = isCash ? -15 : -12;
        }
      } else {
        cupBichoLocker = isCash ? -7 : -4;
      }
    }

    final nextState = state.copyWith(
      dinheiro: state.dinheiro + premio - cupBichoCost,
      carreiraJogos: state.carreiraJogos + 1,
      carreiraVitorias: state.carreiraVitorias + (won ? 1 : 0),
      carreiraDerrotas: state.carreiraDerrotas + (won ? 0 : 1),
      carreiraGolosJogador: state.carreiraGolosJogador + userPlayerGoals,
      carreiraAssistenciasJogador:
          state.carreiraAssistenciasJogador + userPlayerAssists,
      carreiraCortesJogador: state.carreiraCortesJogador + userPlayerTackles,
      relacaoAdeptos: state.relacaoAdeptos + (won ? 8 : -4),
      relacaoDirecao: state.relacaoDirecao + (won ? 6 : -3),
      relacaoBalneario: state.relacaoBalneario + cupBichoLocker,
      reputacao: state.reputacao + repDelta,
      energiaPessoal: state.energiaPessoal - 10,
      equipas: updatedTeams,
      tacaDistrital: updatedCup,
      tacaPortugalPendente: tpPending,
      tacaPortugalAdversario: tpOpponent,
      tacaPortugalForca: tpStrength,
      clearBichoPrometido: true,
      bonusProximoJogo: 0,
      trofeus: nextTrofeus,
      manchetes: [
        wonFinal
            ? 'HISTÓRICO! Campeão da Taça Distrital qualificado para a Taça de Portugal vs $tpOpponent!'
            : 'Taça Distrital: $logTitle ($userGoals-$oppGoals vs ${cup.opponentTeamName}).',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: logTitle,
          detalhe: logDetail,
        ),
        ...state.historico.take(119),
      ],
    );

    return evaluateAchievements(
      nextState,
      won: won,
      cleanSheet: oppGoals == 0,
      userGoals: userGoals,
      wonCup: wonFinal,
    );
  }

  /// Finaliza eliminatória histórica da Taça de Portugal contra um clube da 1.ª Liga!
  CareerState finalizeTacaPortugalMatch({
    required CareerState state,
    required bool won,
    required int userGoals,
    required int oppGoals,
    required double matchRating,
    int userPlayerGoals = 0,
    int userPlayerAssists = 0,
    int userPlayerTackles = 0,
  }) {
    final oppName = state.tacaPortugalAdversario ?? 'Clube da 1.ª Liga';
    final premio = won ? 1600 : 650; // Bilheteira épica + TV mesmo na derrota!
    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    if (won) {
      nextTrofeus.insert(
        0,
        TrophyRecord(
          epoca: state.epoca,
          titulo: 'Tomba-Gigantes • Taça de Portugal',
          detalhe:
              '${state.userTeam.nome} eliminou $oppName ($userGoals-$oppGoals)!',
        ),
      );
    }

    int tpBichoCost = 0;
    int tpBichoLocker = 0;
    if (state.bichoPrometido != null && state.mode == GameMode.treinador) {
      final isCash = state.bichoPrometido == 'dinheiro';
      final needed = isCash ? 250 : 140;
      if (won) {
        if (state.dinheiro + premio >= needed) {
          tpBichoCost = needed;
          tpBichoLocker = isCash ? 10 : 8;
        } else {
          tpBichoLocker = isCash ? -15 : -12;
        }
      } else {
        tpBichoLocker = isCash ? -7 : -4;
      }
    }

    final nextState = state.copyWith(
      dinheiro: state.dinheiro + premio - tpBichoCost,
      carreiraJogos: state.carreiraJogos + 1,
      carreiraVitorias: state.carreiraVitorias + (won ? 1 : 0),
      carreiraDerrotas: state.carreiraDerrotas + (won ? 0 : 1),
      carreiraGolosJogador: state.carreiraGolosJogador + userPlayerGoals,
      carreiraAssistenciasJogador:
          state.carreiraAssistenciasJogador + userPlayerAssists,
      carreiraCortesJogador: state.carreiraCortesJogador + userPlayerTackles,
      relacaoAdeptos: state.relacaoAdeptos + (won ? 20 : 8),
      relacaoDirecao: state.relacaoDirecao + (won ? 16 : 6),
      relacaoBalneario: state.relacaoBalneario + tpBichoLocker,
      reputacao: state.reputacao + (won ? 18 : 5),
      energiaPessoal: state.energiaPessoal - 12,
      tacaPortugalPendente: false,
      clearBichoPrometido: true,
      bonusProximoJogo: 0,
      trofeus: nextTrofeus,
      manchetes: [
        won
            ? 'ESCÂNDALO NA TAÇA DE PORTUGAL! ${state.userTeam.nome} ELIMINOU $oppName ($userGoals-$oppGoals)!'
            : 'Noite de festa na Taça de Portugal: ${state.userTeam.nome} caiu de pé frente ao $oppName (+€$premio).',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: won
              ? 'TOMBA-GIGANTES vs $oppName!'
              : 'Taça de Portugal vs $oppName',
          detalhe: 'Resultado $userGoals-$oppGoals • Receita TV/Bilheteira +€$premio.',
        ),
        ...state.historico.take(119),
      ],
    );

    return evaluateAchievements(
      nextState,
      won: won,
      cleanSheet: oppGoals == 0,
      userGoals: userGoals,
      wonTacaPortugal: won,
    );
  }

  List<MarketListing> generateMarketListings(CareerState state) {
    final listings = <MarketListing>[];
    final rng = Random(state.epoca * 100 + state.jornadaAtual);
    final baseOvr = state.userTeam.forcaBase;

    // DEADLINE DAY: Estrela em saldo relâmpago (-35% preço)!
    if (isDeadlineDay(state)) {
      final starOvr = (baseOvr + 7).clamp(62, 84);
      final star = Player(
        id: 'deadline_${state.epoca}_${state.jornadaAtual}',
        nome: 'Rafael Nogueira (Saldo)',
        posicao: PlayerPosition.ava,
        idade: 23,
        remate: (starOvr + 4).clamp(50, 90),
        passe: starOvr,
        velocidade: (starOvr + 3).clamp(50, 90),
        defesa: (starOvr - 8).clamp(35, 80),
        contratoEpocas: 2,
        salarioJogo: 55,
        titular: false,
      );
      listings.add(MarketListing(
        player: star,
        fromTeamName: 'DEADLINE DAY (-35% Saldo)',
        preco: ((260 + (starOvr - 50) * 18) * 0.65).round(),
        isFreeAgent: true,
      ));
    }

    const freeNames = [
      'Diogo Almeida',
      'Tiago Mendes',
      'Rúben Azevedo',
      'Gonçalo Pinto',
      'Fábio Teixeira',
      'André Moreira',
      'João Marques',
      'Bruno Ribeiro',
    ];
    final positions = [
      PlayerPosition.gr,
      PlayerPosition.def,
      PlayerPosition.med,
      PlayerPosition.ava,
    ];

    for (int i = 0; i < 5; i++) {
      final pos = positions[i % positions.length];
      final ovr = (baseOvr + rng.nextInt(9) - 2).clamp(50, 80);
      final p = Player(
        id: 'free_${state.epoca}_${state.jornadaAtual}_$i',
        nome: freeNames[(i + state.jornadaAtual) % freeNames.length],
        posicao: pos,
        idade: 19 + rng.nextInt(14),
        remate: (ovr + (pos == PlayerPosition.ava ? 5 : -4)).clamp(35, 86),
        passe: (ovr + (pos == PlayerPosition.med ? 5 : -1)).clamp(35, 86),
        velocidade: (ovr + rng.nextInt(5) - 2).clamp(35, 86),
        defesa: (ovr +
                (pos == PlayerPosition.def || pos == PlayerPosition.gr ? 6 : -6))
            .clamp(35, 86),
        contratoEpocas: 1,
        salarioJogo: 40 + (ovr - 50),
        titular: false,
      );
      listings.add(MarketListing(
        player: p,
        fromTeamName: 'Jogador Livre',
        preco: 150 + (p.overall - 50).clamp(0, 30) * 14,
        isFreeAgent: true,
      ));
    }

    // Jogadores reais de outros clubes da mesma série/AF
    final otherTeams =
        state.equipas.where((t) => t.id != state.userTeamId).toList();
    for (final t in otherTeams.take(6)) {
      if (t.plantel.isEmpty) continue;
      final candidate = t.plantel[rng.nextInt(t.plantel.length)];
      final price = 260 + (candidate.overall - 50).clamp(0, 35) * 22;
      listings.add(MarketListing(
        player: candidate.copyWith(titular: false),
        fromTeamId: t.id,
        fromTeamName: t.nome,
        preco: price,
        isFreeAgent: false,
      ));
    }

    return listings;
  }

  (CareerState, String) signPlayer(CareerState state, MarketListing listing) {
    if (!isRegistrationWindowOpen(state)) {
      final dl = registrationDeadlineRound(state);
      return (
        state,
        'Inscrições encerradas desde 31 de Janeiro (J$dl)! Só podes inscrever reforços na próxima época.'
      );
    }
    if (state.dinheiro < listing.preco) {
      return (state, 'Saldo insuficiente (€${listing.preco}).');
    }

    final newPlayer = listing.player.copyWith(
      titular: false,
      contratoEpocas: 1,
      energia: 95,
      moral: 78,
    );

    final updatedTeams = state.equipas.map((t) {
      if (t.id == state.userTeamId) {
        return t.copyWith(plantel: [...t.plantel, newPlayer]);
      }
      if (!listing.isFreeAgent && t.id == listing.fromTeamId) {
        return t.copyWith(
          plantel: t.plantel.where((p) => p.id != listing.player.id).toList(),
        );
      }
      return t;
    }).toList();

    final next = state.copyWith(
      dinheiro: state.dinheiro - listing.preco,
      relacaoAdeptos: state.relacaoAdeptos + 4,
      equipas: updatedTeams,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Reforço contratado: ${newPlayer.nome}',
          detalhe:
              'Vindo de ${listing.fromTeamName} por €${listing.preco} (OVR ${newPlayer.overall}).',
        ),
        ...state.historico.take(119),
      ],
    );
    return (next, '${newPlayer.nome} assinou pelo clube!');
  }

  (CareerState, String) renewContract(CareerState state, String playerId) {
    const cost = 120;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para renovar contrato.');
    }
    String renewedName = 'Jogador';
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.map((p) {
          if (p.id != playerId) return p;
          renewedName = p.nome;
          return p.copyWith(
            contratoEpocas: 1,
            moral: p.moral + 10,
          );
        }).toList(),
      );
    }).toList();

    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        relacaoBalneario: state.relacaoBalneario + 4,
        equipas: updatedTeams,
      ),
      'Vínculo de $renewedName renovado por 1 época!'
    );
  }

  (CareerState, String) acceptPlayerTransferOffer(
    CareerState state,
    PlayerTransferOffer offer,
  ) {
    if (!isRegistrationWindowOpen(state) && !state.epocaTerminada) {
      return (
        state,
        'Janela de inscrições encerrada após 31 de Janeiro! Só podes mudar de clube no fim da época.'
      );
    }
    final userP = state.userPlayer;
    if (userP == null) return (state, 'Sem jogador ativo.');

    final movedPlayer = userP.copyWith(
      titular: true,
      contratoEpocas: 1,
      salarioJogo: offer.salarioPorJogo,
      moral: 85,
    );

    final updatedTeams = state.equipas.map((t) {
      if (t.id == state.userTeamId) {
        return t.copyWith(
          plantel: t.plantel.where((p) => p.id != userP.id).toList(),
        );
      }
      if (t.id == offer.toTeamId) {
        return t.copyWith(plantel: [movedPlayer, ...t.plantel]);
      }
      return t;
    }).toList();

    final next = state.copyWith(
      userTeamId: offer.toTeamId,
      dinheiro: state.dinheiro + offer.premioAssinatura,
      relacaoDirecao: 70,
      relacaoBalneario: 68,
      relacaoAdeptos: 65,
      propostasTransferencia: const [],
      equipas: updatedTeams,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Transferência para ${offer.toTeamName}',
          detalhe:
              'Prémio de assinatura €${offer.premioAssinatura} • €${offer.salarioPorJogo}/mês.',
        ),
        ...state.historico.take(119),
      ],
    );

    return (next, 'Transferência concluída! Bem-vindo ao ${offer.toTeamName}!');
  }

  (CareerState, String) acceptManagerJobOffer(
    CareerState state,
    ManagerJobOffer offer,
  ) {
    final af = PortugalAfsData.findAssociation(state.associacaoId);
    final targetDiv = PortugalAfsData.findDivision(af, offer.divisaoId);
    final targetSeries = targetDiv.findSeries(offer.serieId);

    final sameDivision =
        offer.divisaoId == state.divisaoId && offer.serieId == state.serieId;
    final teams = sameDivision
        ? state.equipas
        : DistritalData.createTeamsFromSeries(
            targetSeries,
            seed: DateTime.now().millisecondsSinceEpoch % 100000,
          );
    final fixtures = sameDivision
        ? state.calendario
        : _generateDoubleRoundRobin(teams.map((t) => t.id).toList());
    final nextCupOpp = teams.firstWhere(
      (t) => t.id != offer.toTeamId,
      orElse: () => teams.first,
    );
    final newRival = teams.firstWhere(
      (t) => t.id != offer.toTeamId,
      orElse: () => teams.first,
    );

    final next = state.copyWith(
      userTeamId: offer.toTeamId,
      rivalId: newRival.id,
      clearRelatorioAdversario: true,
      espiouEstaSemana: false,
      divisaoId: targetDiv.id,
      divisao: targetDiv.nome,
      serieId: targetSeries.id,
      serieNome: targetSeries.nome,
      jornadaAtual: sameDivision ? state.jornadaAtual : 1,
      dinheiro: offer.orcamentoInicial,
      dividaBanco: 0,
      prestacaoJornada: 0,
      nivelBar: 1,
      nivelAcademia: 1,
      nivelRelvado: 1,
      precoBilhete: 5,
      premioJogoAtivo: false,
      jovemPromovidoEstaEpoca: false,
      clearPromessaEpoca: true,
      efeitosAtivos: const [],
      clearEventoAgendado: true,
      relacaoDirecao: 72,
      relacaoBalneario: 68,
      relacaoAdeptos: 65,
      reputacao: state.reputacao + 5,
      propostasTreinador: const [],
      equipas: teams,
      calendario: fixtures,
      tacaDistrital: sameDivision
          ? state.tacaDistrital
          : CupRoundState(
              faseIndex: 0,
              opponentTeamId: nextCupOpp.id,
              opponentTeamName: nextCupOpp.nome,
              opponentStrength: nextCupOpp.forcaBase,
              isHome: _rng.nextBool(),
              eliminatoriaPendente: false,
            ),
      manchetes: [
        'OFICIAL: ${state.managerOrPlayerName} assume o comando técnico do ${offer.toTeamName} (${targetDiv.nome})!',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: sameDivision ? state.jornadaAtual : 1,
          titulo: 'Novo Clube: ${offer.toTeamName}',
          detalhe:
              'Assinatura na ${targetDiv.nome} com orçamento de €${offer.orcamentoInicial}.',
        ),
        ...state.historico.take(119),
      ],
    );

    return (
      next,
      'Bem-vindo ao ${offer.toTeamName} (${targetDiv.nome})! Orçamento: €${offer.orcamentoInicial}.'
    );
  }

  CareerState advanceByeRound(CareerState state) {
    final updatedFixtures = state.calendario.map((f) {
      if (f.jornada != state.jornadaAtual) return f;
      final homeTeam = state.teamById(f.homeTeamId);
      final awayTeam = state.teamById(f.awayTeamId);
      final diff = (homeTeam.forcaEfetiva + 3) - awayTeam.forcaEfetiva;
      return f.copyWith(
        homeGoals: _simulateGoals(diff),
        awayGoals: _simulateGoals(-diff),
        played: true,
      );
    }).toList();

    final roundFixtures =
        updatedFixtures.where((f) => f.jornada == state.jornadaAtual).toList();

    final updatedTeams = state.equipas.map((team) {
      if (team.id == state.userTeamId) {
        return team.copyWith(
          plantel: team.plantel
              .map((p) => p.copyWith(
                    energia: p.energia + 15,
                    lesaoJornadas:
                        p.lesaoJornadas > 0 ? p.lesaoJornadas - 1 : 0,
                    suspensoJornadas:
                        p.suspensoJornadas > 0 ? p.suspensoJornadas - 1 : 0,
                  ))
              .toList(),
        );
      }
      Fixture? match;
      for (final f in roundFixtures) {
        if (f.homeTeamId == team.id || f.awayTeamId == team.id) {
          match = f;
          break;
        }
      }
      if (match == null) return team;
      final tIsHome = match.homeTeamId == team.id;
      final gm = tIsHome ? (match.homeGoals ?? 0) : (match.awayGoals ?? 0);
      final gs = tIsHome ? (match.awayGoals ?? 0) : (match.homeGoals ?? 0);
      return team.copyWith(
        jogos: team.jogos + 1,
        vitorias: team.vitorias + (gm > gs ? 1 : 0),
        empates: team.empates + (gm == gs ? 1 : 0),
        derrotas: team.derrotas + (gm < gs ? 1 : 0),
        golosMarcados: team.golosMarcados + gm,
        golosSofridos: team.golosSofridos + gs,
      );
    }).toList();

    final seasonFinished = state.jornadaAtual >= state.totalJornadas;
    final nextJornada =
        seasonFinished ? state.jornadaAtual : state.jornadaAtual + 1;

    final isPayday =
        state.mode == GameMode.jogador && state.jornadaAtual % 4 == 0;
    int paydayNet = 0;
    int byeWorkDelta = 0;
    String byeDetail = 'A equipa descansou e recuperou +15 de energia.';
    if (isPayday) {
      final sal = state.userPlayer?.salarioJogo ?? 220;
      final jobPay = switch (state.empregoAtual) {
        'cafe_parttime' => 360,
        'armazem' => 620,
        'personal_online' => 780,
        _ => 0,
      };
      final cafe = state.bensPessoais.contains('cafe_vila') ? 260 : 0;
      final exp = playerMonthlyExpenses(state);
      paydayNet = sal;
      byeWorkDelta = jobPay + cafe - exp.total;
      byeDetail =
          'Dia de pagamento mensal (4J): Futebol +€$sal • Conta Trabalho ${byeWorkDelta >= 0 ? "+€$byeWorkDelta" : "-€${byeWorkDelta.abs()}"}.';
    } else if (state.mode == GameMode.treinador &&
        state.bensPessoais.contains('cafe_vila')) {
      paydayNet = 75;
    }
    final loanPayment = state.dividaBanco > 0
        ? state.prestacaoJornada.clamp(0, state.dividaBanco)
        : 0;
    final nextDivida = (state.dividaBanco - loanPayment).clamp(0, 99999);

    final triggerScheduled = state.eventoAgendadoId != null &&
        state.eventoAgendadoJornada != null &&
        nextJornada >= state.eventoAgendadoJornada!;
    final byeContext = state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + paydayNet - loanPayment,
      equipas: updatedTeams,
      calendario: updatedFixtures,
    );
    final nextDilemmaId = triggerScheduled
        ? state.eventoAgendadoId!
        : DilemmaEngine.pickNextDilemma(
            byeContext,
            _rng,
            excludeId: state.dilemaAtualId,
          ).id;

    return state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + paydayNet - loanPayment,
      dinheiroTrabalho: state.dinheiroTrabalho + byeWorkDelta,
      dividaBanco: nextDivida,
      prestacaoJornada: nextDivida == 0 ? 0 : state.prestacaoJornada,
      energiaPessoal: state.energiaPessoal + 15,
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
      acaoSemanaFeita: false,
      declaracaoPreJogo: 'humilde',
      dilemaAtualId: nextDilemmaId,
      clearEventoAgendado: triggerScheduled,
      equipas: updatedTeams,
      calendario: updatedFixtures,
      epocaTerminada: seasonFinished,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Jornada de Folga',
          detalhe: byeDetail,
        ),
        ...state.historico.take(119),
      ],
    );
  }

  CareerState startNextSeason(CareerState state) {
    final pos = state.posicaoAtual;
    final af = PortugalAfsData.findAssociation(state.associacaoId);

    String nextAssocNome = af.nome;
    String nextDivId;
    String nextDivNome;
    String nextSerieId;
    String nextSerieNome;
    SeriesTemplate targetSeries;
    String news;
    bool unlockTacaPortugal = false;
    int promotionBonusObligation = 0;

    if (state.divisaoId == NationalLeaguesData.liga3DivId) {
      if (pos >= state.equipas.length - 1) {
        nextAssocNome = 'FPF Nacional';
        nextDivId = NationalLeaguesData.cpDivId;
        nextDivNome = 'Campeonato de Portugal';
        targetSeries = NationalLeaguesData.campeonatoPortugalSeries;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        news = 'Descida ao Campeonato de Portugal. Hora de regressar à Liga 3!';
      } else {
        nextAssocNome = 'FPF Nacional';
        nextDivId = NationalLeaguesData.liga3DivId;
        nextDivNome = 'Liga 3';
        targetSeries = NationalLeaguesData.liga3Series;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        unlockTacaPortugal = true;
        news = pos == 1
            ? 'CAMPEÃO DA LIGA 3! O clube fez história no futebol português!'
            : 'Nova época na Liga 3 Nacional!';
      }
    } else if (state.divisaoId == NationalLeaguesData.cpDivId) {
      if (pos <= 2) {
        nextAssocNome = 'FPF Nacional';
        nextDivId = NationalLeaguesData.liga3DivId;
        nextDivNome = 'Liga 3';
        targetSeries = NationalLeaguesData.liga3Series;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        unlockTacaPortugal = true;
        promotionBonusObligation = state.mode == GameMode.treinador ? 1800 : 0;
        news = 'SUBIDA HISTÓRICA À LIGA 3! O futebol profissional está à porta!';
      } else if (pos >= state.equipas.length - 1) {
        final topAfDiv = af.divisoes.first;
        targetSeries = topAfDiv.series.first;
        nextDivId = topAfDiv.id;
        nextDivNome = topAfDiv.nome;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        news = 'Regresso à ${topAfDiv.nome} (${af.nome}). Reconstrução imediata!';
      } else {
        nextAssocNome = 'FPF Nacional';
        nextDivId = NationalLeaguesData.cpDivId;
        nextDivNome = 'Campeonato de Portugal';
        targetSeries = NationalLeaguesData.campeonatoPortugalSeries;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        unlockTacaPortugal = true;
        news = 'Nova época no Campeonato de Portugal!';
      }
    } else {
      int divIndex = af.divisoes.indexWhere((d) => d.id == state.divisaoId);
      if (divIndex == -1) divIndex = af.divisoes.length - 1;

      if (pos == 1 && divIndex == 0) {
        // CAMPEÃO DISTRITAL -> SUBIDA AOS NACIONAIS (CAMPEONATO DE PORTUGAL)!
        nextAssocNome = 'FPF Nacional';
        nextDivId = NationalLeaguesData.cpDivId;
        nextDivNome = 'Campeonato de Portugal';
        targetSeries = NationalLeaguesData.campeonatoPortugalSeries;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
        unlockTacaPortugal = true;
        promotionBonusObligation = state.mode == GameMode.treinador ? 1200 : 0;
        news =
            'SUBIDA AOS NACIONAIS! Campeão da ${af.nome} promovido ao Campeonato de Portugal + Taça de Portugal!';
      } else {
        if (pos <= 2 && divIndex > 0) {
          divIndex -= 1;
          promotionBonusObligation = state.mode == GameMode.treinador ? 700 : 0;
          news =
              'SUBIDA DE DIVISÃO! Bem-vindo à ${af.divisoes[divIndex].nome} (${af.nome})!';
        } else if (pos >= state.equipas.length - 1 &&
            divIndex < af.divisoes.length - 1) {
          divIndex += 1;
          news =
              'Descida para a ${af.divisoes[divIndex].nome} (${af.nome}). Hora de reagir!';
        } else {
          news = 'Nova época na ${af.divisoes[divIndex].nome} (${af.nome})!';
        }
        final targetDiv = af.divisoes[divIndex];
        targetSeries = targetDiv.series.first;
        nextDivId = targetDiv.id;
        nextDivNome = targetDiv.nome;
        nextSerieId = targetSeries.id;
        nextSerieNome = targetSeries.nome;
      }
    }

    final freshTeams = DistritalData.createTeamsFromSeries(
      targetSeries,
      seed: DateTime.now().millisecondsSinceEpoch % 100000,
    );

    // Preservar o plantel e upgrades do clube do utilizador (reset de stats da época)
    final oldUserTeam = state.userTeam;
    final preservedUserSquad = oldUserTeam.plantel
        .map((p) => p.copyWith(
              idade: p.idade + 1,
              energia: 95,
              moral: 72,
              lesaoJornadas: 0,
              suspensoJornadas: 0,
              golos: 0,
              assistencias: 0,
              cortes: 0,
              jogos: 0,
              amarelos: 0,
              vermelhos: 0,
              contratoEpocas:
                  p.contratoEpocas > 1 ? p.contratoEpocas - 1 : 1,
            ))
        .toList();

    final resetUserTeam = oldUserTeam.copyWith(
      jogos: 0,
      vitorias: 0,
      empates: 0,
      derrotas: 0,
      golosMarcados: 0,
      golosSofridos: 0,
      plantel: preservedUserSquad,
    );

    final alreadyInDivision = freshTeams.any((t) => t.id == state.userTeamId);
    final mergedTeams = alreadyInDivision
        ? freshTeams
            .map((t) => t.id == state.userTeamId ? resetUserTeam : t)
            .toList()
        : [
            resetUserTeam,
            ...freshTeams.take(freshTeams.length - 1),
          ];

    final fixtures =
        _generateDoubleRoundRobin(mergedTeams.map((t) => t.id).toList());

    final nextCupOpp = mergedTeams.firstWhere(
      (t) => t.id != state.userTeamId,
      orElse: () => mergedTeams.first,
    );

    final giant = NationalLeaguesData.tacaPortugalGiants[
        _rng.nextInt(NationalLeaguesData.tacaPortugalGiants.length)];

    final nextCashAfterPromo = promotionBonusObligation > 0
        ? (state.dinheiro - promotionBonusObligation).clamp(-300, 999999)
        : state.dinheiro;
    final promoNote = promotionBonusObligation > 0
        ? ' Prémio obrigatório de subida pago ao plantel: -€$promotionBonusObligation.'
        : '';

    final nextSeasonState = state.copyWith(
      dinheiro: nextCashAfterPromo,
      associacaoId: af.id,
      associacaoNome: nextAssocNome,
      divisaoId: nextDivId,
      divisao: nextDivNome,
      serieId: nextSerieId,
      serieNome: nextSerieNome,
      rivalId: nextCupOpp.id,
      clearRelatorioAdversario: true,
      espiouEstaSemana: false,
      clearPedidoJogador: true,
      clearAlertaVidaAmadora: true,
      clearBichoPrometido: true,
      preEpocaFeita: false,
      tacaRegioesPendente: false,
      historicoPosicoes: const [],
      tacaPortugalPendente: unlockTacaPortugal,
      tacaPortugalAdversario: unlockTacaPortugal ? giant.$2 : null,
      tacaPortugalForca: unlockTacaPortugal ? giant.$3 : 78,
      epoca: state.epoca + 1,
      jornadaAtual: 1,
      jovemPromovidoEstaEpoca: false,
      clearPromessaEpoca: true,
      efeitosAtivos: const [],
      clearEventoAgendado: true,
      relacaoDirecao: 65,
      relacaoBalneario: 68,
      energiaPessoal: 95,
      moralGeral: 72,
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
      acaoSemanaFeita: false,
      declaracaoPreJogo: 'humilde',
      dilemaAtualId: DilemmaEngine.pickNextDilemma(
        state.copyWith(
          epoca: state.epoca + 1,
          jornadaAtual: 1,
          efeitosAtivos: const [],
          equipas: mergedTeams,
          calendario: fixtures,
        ),
        _rng,
      ).id,
      bonusProximoJogo: 0,
      equipas: mergedTeams,
      calendario: fixtures,
      tacaDistrital: CupRoundState(
        faseIndex: 0,
        opponentTeamId: nextCupOpp.id,
        opponentTeamName: nextCupOpp.nome,
        opponentStrength: nextCupOpp.forcaBase,
        isHome: _rng.nextBool(),
        eliminatoriaPendente: false,
      ),
      propostasTransferencia: const [],
      propostasTreinador: const [],
      epocaTerminada: false,
      despedido: false,
      historico: [
        CareerLogEntry(
          jornada: 1,
          titulo: 'Época ${state.epoca + 1}',
          detalhe: '$news$promoNote',
        ),
        ...state.historico.take(119),
      ],
    );

    return evaluateAchievements(nextSeasonState);
  }

  /// Transição de Carreira (Fase 5): Jogador (35+ anos) pendura as chuteiras e assume o banco como Treinador
  /// preservando integralmente histórico de épocas, estatísticas, rivalidades, medalhas e Jornal Distrital.
  (CareerState, String) retirePlayerToManager(CareerState state) {
    if (state.mode != GameMode.jogador) {
      return (state, 'Já estás no Modo Treinador.');
    }
    final up = state.userPlayer;
    final age = up?.idade ?? 0;
    if (age < 35) {
      return (
        state,
        'Só podes assumir o banco a partir dos 35 anos (idade atual: $age).'
      );
    }

    final club = state.userTeam;
    final remainingSquad =
        club.plantel.where((p) => p.id != state.userPlayerId).toList();

    // Promover um jovem da casa para preencher a vaga deixada pela reforma
    final replacement = Player(
      id: '${club.id}_ret_sub_${state.epoca}',
      nome: 'Diogo Almeida',
      posicao: up?.posicao ?? PlayerPosition.med,
      idade: 18,
      remate: 56,
      passe: 58,
      velocidade: 62,
      defesa: 54,
      energia: 95,
      moral: 75,
      salarioJogo: 180,
      titular: true,
    );
    final nextSquad = [...remainingSquad, replacement];
    final nextCaptain = nextSquad.isNotEmpty
        ? (List<Player>.from(nextSquad)
              ..sort((a, b) => (b.idade + b.overall).compareTo(a.idade + a.overall)))
            .first
            .id
        : state.capitaoId;

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(plantel: nextSquad);
    }).toList();

    final baseTransition = state.copyWith(
      mode: GameMode.treinador,
      clearUserPlayerId: true,
      reformadoComoJogador: true,
      dinheiro: (state.dinheiro + 1500).clamp(1500, 999999),
      capitaoId: nextCaptain,
      reputacao: state.reputacao + 8,
      relacaoDirecao: (state.relacaoDirecao + 10).clamp(65, 100),
      relacaoBalneario: (state.relacaoBalneario + 12).clamp(70, 100),
      relacaoAdeptos: (state.relacaoAdeptos + 15).clamp(70, 100),
      dilemaResolvidoEstaSemana: false,
      clearPromessaEpoca: true,
      equipas: updatedTeams,
      manchetes: [
        'OFICIAL! ${state.managerOrPlayerName} pendura as chuteiras aos $age anos e assume o banco do ${club.nome}!',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Transição para Treinador',
          detalhe:
              '${state.managerOrPlayerName} reformou-se aos $age anos (${state.carreiraGolosJogador} golos, ${state.carreiraAssistenciasJogador} assist.) e assumiu o comando do ${club.nome}.',
        ),
        ...state.historico.take(119),
      ],
    );

    final nextDilemma = DilemmaEngine.pickNextDilemma(baseTransition, _rng);
    final withDilemma = baseTransition.copyWith(dilemaAtualId: nextDilemma.id);
    final (balancedEleven, _) = autoPickBestEleven(withDilemma);
    final finalState = evaluateAchievements(balancedEleven);

    return (
      finalState,
      'Bem-vindo ao banco do ${club.nome}, Mister ${state.managerOrPlayerName}! Todo o teu histórico e conquistas foram preservados.'
    );
  }

  /// Prometer "O Bicho" (prémio monetário ou jantar) antes de dérbi ou Taça (Modo Treinador)
  (CareerState, String) promiseBicho(CareerState state, String tipo) {
    if (state.mode != GameMode.treinador) {
      return (state, 'Apenas o treinador pode prometer o Bicho ao plantel.');
    }
    if (state.bichoPrometido != null) {
      return (state, 'Já prometeste um prémio ao plantel para este jogo!');
    }
    final isCash = tipo == 'dinheiro';
    final cost = isCash ? 250 : 140;
    final boost = isCash ? 4 : 3;
    final moralDelta = isCash ? 8 : 6;
    final label = isCash
        ? 'Prémio Monetário (€$cost se vencer)'
        : 'Jantar de Equipa (€$cost se vencer)';

    final nextState = state.copyWith(
      bichoPrometido: isCash ? 'dinheiro' : 'jantar',
      bonusProximoJogo: state.bonusProximoJogo + boost,
      moralGeral: state.moralGeral + moralDelta,
      relacaoBalneario: state.relacaoBalneario + 5,
      manchetes: [
        'O Bicho está em jogo! ${state.managerOrPlayerName} prometeu $label para incendiar o balneário!',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'O Bicho Prometido',
          detalhe: '$label • +$boost força e +$moralDelta moral para o jogo.',
        ),
        ...state.historico.take(119),
      ],
    );
    return (
      nextState,
      'O Bicho prometido: $label (+$boost força no próximo jogo)!'
    );
  }

  /// Declaração pré-jogo à imprensa (mind games que afetam o jogo e a moral)
  (CareerState, String) setPreMatchStatement(
    CareerState state,
    String statement,
  ) {
    if (state.declaracaoPreJogo == statement) {
      return (state, 'Já escolheste essa declaração para esta jornada.');
    }
    int dRep = 0;
    int dAdeptos = 0;
    int dDisc = 0;
    int dMoral = 0;
    String? headline;
    String feedback;

    switch (statement) {
      case 'confiante':
        dAdeptos = 3;
        dMoral = 3;
        headline =
            '${state.managerOrPlayerName} garante confiança total para a jornada ${state.jornadaAtual}!';
        feedback = 'Declaração Confiante (+2 força em casa, +Moral, +Adeptos).';
        break;
      case 'provocar':
        dRep = 4;
        dAdeptos = 5;
        dDisc = -4;
        headline =
            'Guerra de palavras! ${state.managerOrPlayerName} aquece o ambiente antes do apito inicial!';
        feedback = 'Provocação lançada (+2 ataque / +3 no dérbi, +risco de cartões).';
        break;
      case 'blindar':
        dDisc = 4;
        dMoral = 2;
        feedback = 'Equipa blindada (-2 ataque adversário, mais foco defensivo).';
        break;
      default:
        dDisc = 2;
        feedback = 'Postura Humilde selecionada. Trabalho silencioso antes do jogo.';
    }

    final nextState = state.copyWith(
      declaracaoPreJogo: statement,
      reputacao: state.reputacao + dRep,
      relacaoAdeptos: state.relacaoAdeptos + dAdeptos,
      nivelDisciplina: state.nivelDisciplina + dDisc,
      moralGeral: state.moralGeral + dMoral,
      manchetes: headline != null
          ? [headline, ...state.manchetes.take(7)]
          : state.manchetes,
    );
    return (evaluateAchievements(nextState), feedback);
  }

  /// Ação semanal única (4 opções por modo)
  (CareerState, String) applyWeeklyAction(
    CareerState state,
    String actionId,
  ) {
    if (state.acaoSemanaFeita) {
      return (state, 'Já realizaste a tua ação especial desta semana.');
    }

    int cost = 0;
    int dDirecao = 0;
    int dBalneario = 0;
    int dAdeptos = 0;
    int dEnergia = 0;
    int dMoral = 0;
    int dRep = 0;
    int dVida = 0;
    int dBonus = 0;
    bool healOneInjury = false;
    int boostPlayerStat = 0;
    String title;
    String detail;

    switch (actionId) {
      // Modo Treinador
      case 'analise_video':
        cost = 40;
        dBonus = 2;
        dDirecao = 3;
        dRep = 2;
        title = 'Análise de Vídeo';
        detail = 'Estudaste os pontos fracos do rival (-€40, +2 força no jogo).';
        break;
      case 'jantar_equipa':
        cost = 120;
        dBalneario = 12;
        dMoral = 8;
        title = 'Jantar de Equipa';
        detail = 'Noite de união no restaurante da vila (-€120, +12 Balneário, +8 Moral).';
        break;
      case 'fisio_extra':
        cost = 140;
        dEnergia = 12;
        healOneInjury = true;
        title = 'Sessão Extra de Fisioterapia';
        detail = 'Recuperação física reforçada (-€140, +12 Energia e menos tempo de lesão).';
        break;
      case 'acao_socios':
        cost = 0;
        dAdeptos = 10;
        dRep = 3;
        dEnergia = -5;
        title = 'Encontro com Sócios';
        detail = 'Estiveste na sede a ouvir os adeptos (+10 Adeptos, +3 Reputação, -5 Energia).';
        break;

      // Modo Jogador
      case 'ginasio_extra':
        cost = 45;
        dEnergia = -6;
        boostPlayerStat = 1;
        dMoral = 5;
        title = 'Ginásio Extra';
        detail = 'Evoluíste atributos físicos e técnicos (-€45, +1 atributos, -6 Energia).';
        break;
      case 'jantar_familia':
        cost = 55;
        dVida = 14;
        dEnergia = 10;
        dMoral = 6;
        title = 'Jantar em Família';
        detail = 'Desligaste da pressão do futebol (-€55, +14 Vida Pessoal, +10 Energia).';
        break;
      case 'treino_bola_parada':
        cost = 0;
        dEnergia = -5;
        dBonus = 2;
        dRep = 2;
        title = 'Treino de Bolas Paradas';
        detail = 'Ficaste no campo a bater livres e cantos (+2 força no jogo, -5 Energia).';
        break;
      case 'redes_entrevista':
        cost = 0;
        dAdeptos = 9;
        dRep = 5;
        dVida = -2;
        title = 'Entrevista nas Redes';
        detail = 'Aproximaste-te dos adeptos e ganhaste destaque (+9 Adeptos, +5 Rep).';
        break;
      default:
        return (state, 'Ação desconhecida.');
    }

    if (cost > 0 && state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para esta ação semanal.');
    }

    final updatedTeams = state.equipas.map((team) {
      if (team.id != state.userTeamId) return team;
      final updatedSquad = team.plantel.map((p) {
        if (healOneInjury) {
          final nextInj = p.lesaoJornadas > 0 ? p.lesaoJornadas - 1 : 0;
          return p.copyWith(
            energia: p.energia + 10,
            lesaoJornadas: nextInj,
          );
        }
        if (boostPlayerStat > 0 && p.id == state.userPlayerId) {
          return p.copyWith(
            remate: p.remate + 1,
            velocidade: p.velocidade + 1,
            defesa: p.defesa + 1,
            passe: p.passe + 1,
          );
        }
        if (actionId == 'jantar_equipa') {
          return p.copyWith(moral: p.moral + 6);
        }
        return p;
      }).toList();
      return team.copyWith(plantel: updatedSquad);
    }).toList();

    final nextState = state.copyWith(
      acaoSemanaFeita: true,
      dinheiro: state.dinheiro - cost,
      relacaoDirecao: state.relacaoDirecao + dDirecao,
      relacaoBalneario: state.relacaoBalneario + dBalneario,
      relacaoAdeptos: state.relacaoAdeptos + dAdeptos,
      energiaPessoal: state.energiaPessoal + dEnergia,
      moralGeral: state.moralGeral + dMoral,
      reputacao: state.reputacao + dRep,
      relacaoVidaPessoal: state.relacaoVidaPessoal + dVida,
      bonusProximoJogo: state.bonusProximoJogo + dBonus,
      equipas: updatedTeams,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: title,
          detalhe: detail,
        ),
        ...state.historico.take(119),
      ],
    );

    return (evaluateAchievements(nextState), detail);
  }

  /// Gala de Fim de Época da Associação (Jogador do Ano, Treinador do Ano, Bota de Ouro e Onze Ideal)
  static SeasonGalaAwards buildSeasonGalaAwards(CareerState state) {
    final table = state.tabelaClassificativa;
    final champion = table.first;

    Player? bestScorer;
    String bestScorerTeam = '';
    Player? bestOverall;
    String bestOverallTeam = '';
    final allPlayers = <(Player, String)>[];

    for (final t in state.equipas) {
      for (final p in t.plantel) {
        allPlayers.add((p, t.sigla));
        if (bestScorer == null || p.golos > bestScorer.golos) {
          bestScorer = p;
          bestScorerTeam = t.nome;
        }
        final scoreP = p.overall + p.golos * 3 + p.assistencias * 2;
        final scoreBest = bestOverall == null
            ? -1
            : bestOverall.overall +
                bestOverall.golos * 3 +
                bestOverall.assistencias * 2;
        if (scoreP > scoreBest) {
          bestOverall = p;
          bestOverallTeam = t.nome;
        }
      }
    }

    List<String> pickPos(PlayerPosition pos, int count) {
      final list = allPlayers.where((e) => e.$1.posicao == pos).toList()
        ..sort((a, b) => (b.$1.overall + b.$1.golos * 3)
            .compareTo(a.$1.overall + a.$1.golos * 3));
      return list
          .take(count)
          .map((e) => '${pos.shortLabel} ${e.$1.nome} (${e.$2})')
          .toList();
    }

    final onze = [
      ...pickPos(PlayerPosition.gr, 1),
      ...pickPos(PlayerPosition.def, 4),
      ...pickPos(PlayerPosition.med, 3),
      ...pickPos(PlayerPosition.ava, 3),
    ];

    final userWonManager =
        state.mode == GameMode.treinador && state.posicaoAtual <= 2;

    return SeasonGalaAwards(
      jogadorDoAno: bestOverall?.nome ?? state.managerOrPlayerName,
      jogadorDoAnoDetalhe:
          '$bestOverallTeam • OVR ${bestOverall?.overall ?? 68} • ${bestOverall?.golos ?? 0}G ${bestOverall?.assistencias ?? 0}A',
      treinadorDoAno: userWonManager
          ? state.managerOrPlayerName
          : 'Técnico do ${champion.nome}',
      treinadorDoAnoDetalhe: userWonManager
          ? '${state.userTeam.nome} (${state.posicaoAtual}.º • ${state.userTeam.pontos} pts)'
          : '${champion.nome} (Campeão • ${champion.pontos} pts)',
      botaDeOuro: bestScorer?.nome ?? 'Sem golos',
      botaDeOuroDetalhe: '$bestScorerTeam • ${bestScorer?.golos ?? 0} golos',
      onzeIdeal: onze,
    );
  }

  /// Pré-Época & Torneio das Festas da Vila (3 amigáveis antes da J1)
  (CareerState, String) playPreSeasonTournament(CareerState state) {
    if (state.preEpocaFeita) {
      return (state, 'Já disputaste o Torneio de Pré-Época desta temporada.');
    }
    int wins = 0;
    final results = <String>[];
    for (int i = 0; i < 3; i++) {
      final ug = 1 + _rng.nextInt(3);
      final og = _rng.nextInt(3);
      if (ug > og) wins++;
      results.add('$ug-$og');
    }
    final wonCup = wins >= 2;
    final isPlayer = state.mode == GameMode.jogador;
    final cash = isPlayer ? (wonCup ? 60 : 25) : (wonCup ? 360 : 190);
    final cashLabel = isPlayer ? 'Prémio de Pré-Época' : 'Bilheteira';
    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    if (wonCup) {
      nextTrofeus.insert(
        0,
        TrophyRecord(
          epoca: state.epoca,
          titulo: 'Taça das Festas da Vila (Pré-Época)',
          detalhe: '${state.userTeam.nome} • $wins vitórias (${results.join(", ")})',
        ),
      );
    }

    final nextState = state.copyWith(
      preEpocaFeita: true,
      dinheiro: state.dinheiro + cash,
      moralGeral: state.moralGeral + (wonCup ? 8 : 4),
      quimicaOnze: state.quimicaOnze + 7,
      bonusProximoJogo: state.bonusProximoJogo + 2,
      trofeus: nextTrofeus,
      manchetes: [
        wonCup
            ? 'Pré-época de sonho! ${state.userTeam.nome} vence a Taça das Festas da Vila (${results.join(", ")})!'
            : 'Pré-época concluída (${results.join(", ")}): equipa ganha ritmo para a 1.ª jornada.',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Torneio de Pré-Época',
          detalhe: 'Resultados: ${results.join(", ")} • $cashLabel +€$cash • +7 Química.',
        ),
        ...state.historico.take(119),
      ],
    );
    return (
      nextState,
      wonCup
          ? 'Venceste a Taça das Festas da Vila (${results.join(", ")})! +€$cash e +7 Química!'
          : 'Pré-época concluída (${results.join(", ")}). +€$cash e +7 Química!'
    );
  }

  /// Finaliza jogo da Seleção da Associação (Taça das Regiões)
  CareerState finalizeTacaRegioesMatch({
    required CareerState state,
    required bool won,
    required int userGoals,
    required int oppGoals,
  }) {
    final opp = state.tacaRegioesAdversario ?? 'Seleção Regional';
    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    if (won) {
      nextTrofeus.insert(
        0,
        TrophyRecord(
          epoca: state.epoca,
          titulo: 'Taça das Regiões • Seleção ${state.associacaoNome}',
          detalhe: 'Vitória $userGoals-$oppGoals frente à $opp!',
        ),
      );
    }
    return evaluateAchievements(
      state.copyWith(
        tacaRegioesPendente: false,
        dinheiro: state.dinheiro + (won ? 400 : 150),
        reputacao: state.reputacao + (won ? 14 : 5),
        relacaoAdeptos: state.relacaoAdeptos + (won ? 12 : 4),
        trofeus: nextTrofeus,
        manchetes: [
          won
              ? 'ORGULHO REGIONAL! ${state.managerOrPlayerName} brilha pela Seleção ${state.associacaoNome} ($userGoals-$oppGoals vs $opp)!'
              : 'Boa prestação pela Seleção ${state.associacaoNome} frente à $opp ($userGoals-$oppGoals).',
          ...state.manchetes.take(7),
        ],
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Taça das Regiões ($userGoals-$oppGoals)',
            detalhe: 'Seleção ${state.associacaoNome} vs $opp.',
          ),
          ...state.historico.take(119),
        ],
      ),
      won: won,
      userGoals: userGoals,
    );
  }

  /// Contratar Equipa Técnica (Adjunto, Preparador Físico ou Treinador de GR)
  (CareerState, String) hireStaff(CareerState state, String staffKey) {
    if (state.staffContratado == staffKey) {
      return (state, 'Já tens este elemento na equipa técnica.');
    }
    final (cost, label, bonus) = switch (staffKey) {
      'adjunto' => (450, 'Treinador Adjunto (+2 Força Tática)', 2),
      'fisico' => (400, 'Preparador Físico (-fadiga e lesões)', 1),
      _ => (380, 'Treinador de Guarda-Redes (+Defesa)', 2),
    };
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para contratar $label.');
    }
    final nextEffects = List<String>.from(state.efeitosAtivos);
    if (staffKey == 'fisico' && !nextEffects.contains('staff_fisico')) {
      nextEffects.add('staff_fisico');
    } else if (staffKey == 'adjunto' && !nextEffects.contains('adjunto_veterano')) {
      nextEffects.add('adjunto_veterano');
    }
    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        staffContratado: staffKey,
        efeitosAtivos: nextEffects,
        bonusProximoJogo: state.bonusProximoJogo + bonus,
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Equipa Técnica Reforçada',
            detalhe: '$label (-€$cost, +€30/jorn. manutenção).',
          ),
          ...state.historico.take(119),
        ],
      ),
      '$label contratado (-€$cost)!'
    );
  }

  /// Personalizar nome do Parque de Jogos / Estádio
  (CareerState, String) renameStadium(CareerState state, String rawName) {
    final safe = _sanitizeName(rawName, 'Parque de Jogos ${state.userTeam.nome}');
    return (
      state.copyWith(nomeEstadio: safe),
      'Estádio atualizado para "$safe"!'
    );
  }

  /// Expandir bancadas / cobertura do Parque de Jogos (Nv 1 -> 3)
  (CareerState, String) upgradeStands(CareerState state) {
    if (state.nivelBancada >= 3) {
      return (state, 'As bancadas já estão no nível máximo (Bancada Coberta)!');
    }
    final cost = state.nivelBancada == 1 ? 600 : 1100;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para obras nas bancadas.');
    }
    final nextLevel = state.nivelBancada + 1;
    final label = nextLevel == 2 ? 'Bancada Lateral Nova' : 'Bancada Coberta';
    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        nivelBancada: nextLevel,
        relacaoAdeptos: state.relacaoAdeptos + 10,
        historico: [
          CareerLogEntry(
            jornada: state.jornadaAtual,
            titulo: 'Obras no Estádio: $label',
            detalhe: '-€$cost • +€45 extra de bilheteira em casa.',
          ),
          ...state.historico.take(119),
        ],
      ),
      '$label concluída (+€45/jogo em casa)!'
    );
  }

  /// Empréstimo de jovem promessa de clube dos Nacionais (Modo Treinador)
  (CareerState, String) loanNationalPlayer(CareerState state) {
    if (!isRegistrationWindowOpen(state)) {
      final dl = registrationDeadlineRound(state);
      return (
        state,
        'Inscrições encerradas desde 31 de Janeiro (J$dl)! Empréstimos só reabrem na próxima época.'
      );
    }
    const fee = 220;
    if (state.dinheiro < fee) {
      return (state, 'Saldo insuficiente (€$fee) para taxa de empréstimo.');
    }
    if (state.userTeam.plantel.length >= 32) {
      return (state, 'Plantel cheio (32 jogadores). Vende alguém primeiro.');
    }
    final pos = PlayerPosition.values[1 + _rng.nextInt(3)];
    final ovr = 68 + _rng.nextInt(6);
    final loanee = Player(
      id: 'loan_${state.epoca}_${state.jornadaAtual}_${_rng.nextInt(999)}',
      nome: 'Martim Tavares (Emp.)',
      posicao: pos,
      idade: 19 + _rng.nextInt(3),
      remate: pos == PlayerPosition.ava ? ovr + 4 : ovr - 4,
      passe: pos == PlayerPosition.med ? ovr + 4 : ovr - 2,
      velocidade: ovr + 2,
      defesa: pos == PlayerPosition.def ? ovr + 4 : ovr - 6,
      energia: 95,
      moral: 80,
      salarioJogo: 190,
      contratoEpocas: 1,
      titular: false,
    );
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(plantel: [...t.plantel, loanee]);
    }).toList();
    return (
      state.copyWith(
        dinheiro: state.dinheiro - fee,
        equipas: updatedTeams,
        manchetes: [
          'Reforço dos Nacionais! ${loanee.nome} (${pos.shortLabel}, OVR ${loanee.overall}) chega por empréstimo ao ${state.userTeam.nome}.',
          ...state.manchetes.take(7),
        ],
      ),
      '${loanee.nome} (${pos.shortLabel}, OVR ${loanee.overall}) chegou por empréstimo (-€$fee)!'
    );
  }

  /// Renovar contrato de um jogador do plantel (1 época — padrão distrital)
  (CareerState, String) renewPlayerContract(
    CareerState state,
    String playerId,
  ) {
    const cost = 120;
    if (state.dinheiro < cost) {
      return (state, 'Saldo insuficiente (€$cost) para renovar contrato.');
    }
    String renewedName = 'Jogador';
    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel.map((p) {
          if (p.id != playerId) return p;
          renewedName = p.nome;
          return p.copyWith(
            contratoEpocas: 1,
            moral: p.moral + 10,
          );
        }).toList(),
      );
    }).toList();
    return (
      state.copyWith(
        dinheiro: state.dinheiro - cost,
        relacaoBalneario: state.relacaoBalneario + 4,
        equipas: updatedTeams,
      ),
      'Vínculo de $renewedName renovado por 1 época (-€$cost, +10 Moral)!'
    );
  }

  /// Recusar proposta de transferência (Modo Jogador) -> +Lealdade e +Adeptos
  (CareerState, String) rejectPlayerTransferOffer(
    CareerState state,
    PlayerTransferOffer offer,
  ) {
    final remaining = state.propostasTransferencia
        .where((o) => o.toTeamId != offer.toTeamId)
        .toList();
    final next = state.copyWith(
      propostasTransferencia: remaining,
      nivelLealdade: state.nivelLealdade + 6,
      relacaoAdeptos: state.relacaoAdeptos + 5,
      relacaoBalneario: state.relacaoBalneario + 4,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Proposta Recusada: ${offer.toTeamName}',
          detalhe:
              'Mantiveste lealdade ao ${state.userTeam.nome} (+6 Lealdade, +5 Adeptos).',
        ),
        ...state.historico.take(119),
      ],
    );
    return (
      next,
      'Recusaste a proposta do ${offer.toTeamName}! Os adeptos aplaudem a tua lealdade (+6 Lealdade).'
    );
  }

  /// Recusar convite de outro clube (Modo Treinador) -> +Lealdade e +Direção
  (CareerState, String) rejectManagerJobOffer(
    CareerState state,
    ManagerJobOffer offer,
  ) {
    final remaining = state.propostasTreinador
        .where((o) => o.toTeamId != offer.toTeamId)
        .toList();
    final next = state.copyWith(
      propostasTreinador: remaining,
      nivelLealdade: state.nivelLealdade + 6,
      relacaoDirecao: state.relacaoDirecao + 5,
      relacaoAdeptos: state.relacaoAdeptos + 4,
    );
    return (
      next,
      'Recusaste o convite do ${offer.toTeamName} e reafirmaste compromisso com o ${state.userTeam.nome}!'
    );
  }

  /// Negociar contraproposta de transferência (+20% salário e prémio) — Modo Jogador
  (CareerState, String) negotiateTransferOffer(
    CareerState state,
    PlayerTransferOffer offer,
  ) {
    final chance =
        (0.45 + (state.reputacao * 0.004) + (state.nivelAgente - 1) * 0.12)
            .clamp(0.35, 0.88);
    final accepted = _rng.nextDouble() < chance;
    if (!accepted) {
      final remaining = state.propostasTransferencia
          .where((o) => o.toTeamId != offer.toTeamId)
          .toList();
      return (
        state.copyWith(propostasTransferencia: remaining),
        '${offer.toTeamName} considerou a exigência alta e retirou a proposta!'
      );
    }
    final upgraded = PlayerTransferOffer(
      toTeamId: offer.toTeamId,
      toTeamName: offer.toTeamName,
      divisaoNome: offer.divisaoNome,
      premioAssinatura: (offer.premioAssinatura * 1.20).round(),
      salarioPorJogo: (offer.salarioPorJogo * 1.20).round(),
    );
    final nextOffers = state.propostasTransferencia
        .map((o) => o.toTeamId == offer.toTeamId ? upgraded : o)
        .toList();
    return (
      state.copyWith(propostasTransferencia: nextOffers),
      'Negociação ganha! ${offer.toTeamName} subiu para €${upgraded.salarioPorJogo}/mês e €${upgraded.premioAssinatura} de prémio!'
    );
  }

  /// Escolher Parceiro de Ataque / Química no balneário (Modo Jogador)
  (CareerState, String) setAttackPartner(CareerState state, String playerId) {
    final partner = state.userTeam.plantel.firstWhere(
      (p) => p.id == playerId,
      orElse: () => state.userTeam.plantel.first,
    );
    return (
      state.copyWith(
        parceiroAtaqueId: partner.id,
        quimicaOnze: state.quimicaOnze + 8,
        relacaoBalneario: state.relacaoBalneario + 5,
      ),
      'Parceiro definido: ${partner.nome} (+8 Química em campo)!'
    );
  }

  /// Criar Carreira em Modo Desafios / Cenário Rápido (5–6 jornadas finais)
  CareerState createChallengeCareer(ChallengeScenario scenario) {
    final af = PortugalAfsData.findAssociation(scenario.associacaoId);
    final div = PortugalAfsData.findDivision(af, scenario.divisaoId);
    final series = div.series[_rng.nextInt(div.series.length)];
    final selectedTeam =
        series.clubes[_rng.nextInt(series.clubes.length)].id;

    final base = createNewCareer(
      mode: scenario.mode,
      name: scenario.mode == GameMode.treinador
          ? 'Mister Desafio'
          : 'Craque Desafio',
      associacaoId: af.id,
      divisaoId: div.id,
      serieId: series.id,
      selectedTeamId: selectedTeam,
      playerPosition: scenario.mode == GameMode.jogador ? PlayerPosition.ava : null,
    );

    final startRound =
        (base.totalJornadas - scenario.jornadasRestantes + 1).clamp(1, base.totalJornadas);
    final playedRounds = startRound - 1;

    // Simular jornadas anteriores para montar tabela realista do cenário
    final simTeams = <Team>[];
    for (int i = 0; i < base.equipas.length; i++) {
      final t = base.equipas[i];
      final isUser = t.id == base.userTeamId;
      int v;
      if (isUser && scenario.id == 'missao_salvacao') {
        v = (playedRounds * 0.15).round();
      } else if (isUser && scenario.id == 'missao_sprint_titulo') {
        v = (playedRounds * 0.68).round();
      } else {
        v = (playedRounds * (0.30 + (i % 5) * 0.10)).round();
      }
      final e = (playedRounds - v) ~/ 3;
      final d = (playedRounds - v - e).clamp(0, playedRounds);
      simTeams.add(t.copyWith(
        jogos: playedRounds,
        vitorias: v,
        empates: e,
        derrotas: d,
        golosMarcados: v * 2 + e,
        golosSofridos: d * 2 + e,
      ));
    }

    final simFixtures = base.calendario
        .map((f) => f.jornada < startRound
            ? f.copyWith(played: true, homeGoals: 1, awayGoals: 1)
            : f)
        .toList();

    return base.copyWith(
      jornadaAtual: startRound,
      dinheiro: scenario.id == 'missao_taca_zero' ? 150 : base.dinheiro,
      preEpocaFeita: true,
      equipas: simTeams,
      calendario: simFixtures,
      tacaDistrital: scenario.id == 'missao_taca_zero'
          ? CupRoundState(
              faseIndex: 4,
              opponentTeamId: simTeams.last.id,
              opponentTeamName: simTeams.last.nome,
              opponentStrength: simTeams.last.forcaBase + 4,
              isHome: true,
              eliminatoriaPendente: true,
            )
          : base.tacaDistrital,
      desafioAtivoId: scenario.id,
      desafioTitulo: scenario.titulo,
      desafioObjetivo: scenario.objetivo,
      manchetes: [
        'MODO DESAFIO: ${scenario.titulo} — ${scenario.objetivo}',
        ...base.manchetes.take(6),
      ],
    );
  }

  int _simulateGoals(int strengthDiff) {
    final base = (1.15 + (strengthDiff * 0.035)).clamp(0.25, 3.0);
    int goals = 0;
    for (int i = 0; i < 5; i++) {
      if (_rng.nextDouble() < base / 4.2) {
        goals++;
      }
    }
    return goals;
  }
}
