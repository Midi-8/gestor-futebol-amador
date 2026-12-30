import 'dart:math';
import '../data/distrital_data.dart';
import '../data/portugal_afs_data.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/dilemma_event.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/player.dart';
import '../models/sponsor.dart';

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

class GameEngine {
  final Random _rng;

  GameEngine({Random? rng}) : _rng = rng ?? Random();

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
            remate: pos == PlayerPosition.ava ? 65 : 54,
            passe: pos == PlayerPosition.med ? 66 : 56,
            velocidade: 64,
            defesa: pos == PlayerPosition.def ? 65 : 46,
            energia: 96,
            moral: 75,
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
    final firstDilemma = _pickRandomDilemma(mode, null);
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
      dinheiro: mode == GameMode.treinador ? 1800 : 450,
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

  DilemmaEvent _pickRandomDilemma(GameMode mode, String? excludeId,
      {List<String> activeEffects = const []}) {
    final eligible = DistritalData.dilemas.where((d) {
      if (d.isFollowUpOnly) return false;
      final modeOk = d.onlyMode == null || d.onlyMode == mode;
      // Não repetir dilemas cujo efeito permanente já está ativo
      final alreadyActive = d.opcoes.any((o) =>
          o.ativarEfeito != null && activeEffects.contains(o.ativarEfeito));
      return modeOk && d.id != excludeId && !alreadyActive;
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

    final msg = injuredName != null
        ? '${option.consequenciaTexto} (Aviso: $injuredName lesionou-se!)'
        : option.consequenciaTexto;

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
      eventoAgendadoId: option.agendarEventoId ?? state.eventoAgendadoId,
      eventoAgendadoJornada: option.agendarEventoId != null
          ? state.jornadaAtual + option.agendarEmJornadas
          : state.eventoAgendadoJornada,
      equipas: updatedTeams,
      manchetes: (option.ativarEfeito != null ||
              option.desbloquearHabilidade != null)
          ? ['${event.titulo}: ${option.texto}', ...state.manchetes.take(7)]
          : state.manchetes,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: event.titulo,
          detalhe: '${option.texto} — $msg',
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
      'sem_emprego' => 'Foco Total no Futebol (€0/jorn., +8 Energia)',
      'armazem' => 'Turno no Armazém (+€170/jorn., -13 Energia)',
      'personal_online' => 'Treino Online (+€220/jorn., -4 Energia)',
      _ => 'Part-Time no Café (+€95/jorn., -6 Energia)',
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
          return p.copyWith(remate: p.remate + 2, passe: p.passe + 2);
        }).toList(),
      );
    }).toList();

    final title = switch (skillKey) {
      'pe_canhao' => 'Pé Canhão (remates mais rápidos e imunes à lama)',
      'mestre_curva' => 'Mestre da Trivela (curva extra em livres e cantos)',
      'sangue_frio' => 'Sangue Frio (GR mais lento nos penáltis e 1v1)',
      'pulmao_aco' => 'Pulmão de Aço (desgaste físico muito menor)',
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

  (CareerState, String) setSeasonPromise(CareerState state, String promiseKey) {
    final isPlayer = state.mode == GameMode.jogador;
    int cashBonus;
    int fansDelta;
    String label;
    switch (promiseKey) {
      case 'titulo':
        cashBonus = isPlayer ? 350 : 600;
        fansDelta = 10;
        label = isPlayer
            ? 'Levar o clube ao Título (1.º lugar)'
            : 'Lutar pelo Título (1.º lugar)';
        break;
      case 'subida':
        cashBonus = isPlayer ? 200 : 320;
        fansDelta = 6;
        label = isPlayer
            ? 'Brilhar e acabar no Top 3'
            : 'Lutar pela Subida (Top 3)';
        break;
      default:
        cashBonus = isPlayer ? 100 : 120;
        fansDelta = 0;
        label = isPlayer
            ? 'Consolidar lugar e garantir manutenção'
            : 'Garantir Manutenção Segura';
        break;
    }

    final next = state.copyWith(
      promessaEpoca: promiseKey,
      dinheiro: state.dinheiro + cashBonus,
      relacaoAdeptos: state.relacaoAdeptos + fansDelta,
      relacaoDirecao: state.relacaoDirecao + 5,
      manchetes: [
        isPlayer
            ? '${state.managerOrPlayerName} define meta pessoal: "$label" (+€$cashBonus de prémio de assinatura).'
            : '${state.managerOrPlayerName} promete à Direção: "$label" (+€$cashBonus de orçamento).',
        ...state.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: isPlayer ? 'Meta Pessoal da Época' : 'Promessa à Direção',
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
          'Agente Desportivo evoluído para Nível $nextAg (+salário/jogo e melhores propostas)!'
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
    return (
      state.copyWith(
        dinheiro: state.dinheiro - paid,
        dividaBanco: 0,
        prestacaoJornada: 0,
        relacaoDirecao: state.relacaoDirecao + 6,
        reputacao: state.reputacao + 3,
      ),
      'Empréstimo liquidado antecipadamente (-€$paid)! Clube livre de dívidas.'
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

  MatchSummaryResult finalizeRound({
    required CareerState state,
    required Fixture userFixture,
    required int homeGoals,
    required int awayGoals,
    required int userPlayerGoals,
    required int userPlayerAssists,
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

          int newInjury = 0;
          final injuryRate =
              state.efeitosAtivos.contains('staff_fisico') ? 0.11 : 0.24;
          if (participated &&
              nextEnergy < 38 &&
              _rng.nextDouble() < injuryRate &&
              lesaoNoticia == null) {
            newInjury = 2;
            lesaoNoticia =
                '${p.nome} lesionou-se por excesso de fadiga (2 jornadas).';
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

          return p.copyWith(
            energia: nextEnergy,
            moral: p.moral + (won ? 5 : (drew ? 1 : -5)),
            jogos: participated ? p.jogos + 1 : p.jogos,
            golos: p.golos + (isUserP ? userPlayerGoals : 0),
            assistencias: p.assistencias + (isUserP ? userPlayerAssists : 0),
            amarelos: totalYellows,
            vermelhos: p.vermelhos + gotRed,
            lesaoJornadas: newInjury,
            suspensoJornadas: newSusp,
            titular: (newInjury > 0 || newSusp > 0) ? false : p.titular,
          );
        }).toList();

        // Distribuir golos restantes da equipa do utilizador pelos avançados/médios
        int extraGoals = (gm - userPlayerGoals).clamp(0, 10);
        if (extraGoals > 0) {
          final scorers = updatedSquad
              .where((p) =>
                  p.titular &&
                  p.id != state.userPlayerId &&
                  (p.posicao == PlayerPosition.ava ||
                      p.posicao == PlayerPosition.med))
              .toList();
          if (scorers.isNotEmpty) {
            final goalMap = <String, int>{};
            for (int g = 0; g < extraGoals; g++) {
              final chosen = scorers[_rng.nextInt(scorers.length)];
              goalMap[chosen.id] = (goalMap[chosen.id] ?? 0) + 1;
            }
            updatedSquad = updatedSquad
                .map((p) => goalMap.containsKey(p.id)
                    ? p.copyWith(golos: p.golos + goalMap[p.id]!)
                    : p)
                .toList();
          }
        }
      } else if (gm > 0 && updatedSquad.isNotEmpty) {
        // Simular marcadores das outras equipas da liga para o ranking de Melhores Marcadores
        final scorers = updatedSquad
            .where((p) =>
                p.posicao == PlayerPosition.ava ||
                p.posicao == PlayerPosition.med)
            .toList();
        if (scorers.isNotEmpty) {
          final goalMap = <String, int>{};
          for (int g = 0; g < gm; g++) {
            final chosen = scorers[_rng.nextInt(scorers.length)];
            goalMap[chosen.id] = (goalMap[chosen.id] ?? 0) + 1;
          }
          updatedSquad = updatedSquad
              .map((p) => goalMap.containsKey(p.id)
                  ? p.copyWith(
                      golos: p.golos + goalMap[p.id]!,
                      jogos: p.jogos + 1,
                    )
                  : p)
              .toList();
        }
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

    if (state.mode == GameMode.treinador) {
      final ticketMult = state.precoBilhete == 3
          ? 0.72
          : (state.precoBilhete == 8 ? 1.45 : 1.0);
      final bilheteiraBase = isHome
          ? ((120 + (state.relacaoAdeptos * 3)) * ticketMult).round()
          : 0;
      final bilheteiraFinal = derby ? bilheteiraBase * 2 : bilheteiraBase;
      if (bilheteiraFinal > 0) {
        receitasBrutas += bilheteiraFinal;
        detalhesFinanceiros.add(
            'Bilheteira${derby ? " (Dérbi 2x)" : ""}: +€$bilheteiraFinal');
      }

      final barIncome = isHome
          ? (state.nivelBar == 1 ? 0 : (state.nivelBar == 2 ? 120 : 260))
          : 0;
      if (barIncome > 0) {
        receitasBrutas += barIncome;
        detalhesFinanceiros.add('Bar do Clube: +€$barIncome');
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
    } else {
      final salario = state.userPlayer?.salarioJogo ?? 45;
      receitasBrutas += salario;
      detalhesFinanceiros.add('Salário de Jogo: +€$salario');

      final premioResultado = won ? 110 : (drew ? 45 : 15);
      receitasBrutas += premioResultado;
      detalhesFinanceiros.add('Prémio de Resultado: +€$premioResultado');

      final goalAssistBonus = (userPlayerGoals * 25) + (userPlayerAssists * 15);
      if (goalAssistBonus > 0) {
        receitasBrutas += goalAssistBonus;
        detalhesFinanceiros.add('Bónus Golos/Assistências: +€$goalAssistBonus');
      }

      final agentBonus = (state.nivelAgente - 1) * 40;
      if (agentBonus > 0) {
        receitasBrutas += agentBonus;
        detalhesFinanceiros.add('Bónus Agente Desportivo: +€$agentBonus');
      }

      final patrocinioValor = (state.patrocinador?.valorPorJogo ?? 0) ~/ 2;
      if (patrocinioValor > 0) {
        receitasBrutas += patrocinioValor;
        detalhesFinanceiros.add('Patrocínio Pessoal: +€$patrocinioValor');
      }

      if (state.efeitosAtivos.contains('patrocinio_redes')) {
        receitasBrutas += 65;
        detalhesFinanceiros.add('Parceria Redes Sociais: +€65');
      }

      if (state.bensPessoais.contains('cafe_vila')) {
        receitasBrutas += 75;
        detalhesFinanceiros.add('Café da Vila (Passivo): +€75');
      }

      // Rendimento do Trabalho Semanal (Vida Dupla no Distrital)
      final jobPay = switch (state.empregoAtual) {
        'cafe_parttime' => 95,
        'armazem' => 170,
        'personal_online' => 220,
        _ => 0,
      };
      if (jobPay > 0) {
        receitasBrutas += jobPay;
        final jobName = switch (state.empregoAtual) {
          'armazem' => 'Turno Armazém',
          'personal_online' => 'Treino Online',
          _ => 'Part-Time Café',
        };
        detalhesFinanceiros.add('$jobName: +€$jobPay');
      }
    }

    if (loanPayment > 0) {
      detalhesFinanceiros.add('Prestação Bancária: -€$loanPayment');
    }

    final receitasTotais = receitasBrutas - loanPayment;

    final ratingBonus = ((matchRating - 6.5) * 2).round();
    final deltaDirecao = (won ? 6 : (drew ? 1 : -7)) + (ratingBonus ~/ 2);
    final deltaBalneario = (won ? 5 : (drew ? 1 : -5)) + (userPlayerAssists * 2);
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
    final nextDilemmaId = triggerScheduled
        ? state.eventoAgendadoId!
        : _pickRandomDilemma(
            state.mode,
            state.dilemaAtualId,
            activeEffects: state.efeitosAtivos,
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

    // Avaliar Promessa à Direção no fim da época
    if (seasonFinished && provisionalState.promessaEpoca != null) {
      final pos = provisionalState.posicaoAtual;
      final p = provisionalState.promessaEpoca!;
      final kept = (p == 'titulo' && pos == 1) ||
          (p == 'subida' && pos <= 3) ||
          (p == 'manutencao' && pos <= provisionalState.equipas.length - 2);
      provisionalState = provisionalState.copyWith(
        dinheiro: provisionalState.dinheiro + (kept ? 500 : 0),
        relacaoDirecao: provisionalState.relacaoDirecao + (kept ? 18 : -22),
        reputacao: provisionalState.reputacao + (kept ? 12 : -8),
        manchetes: [
          kept
              ? 'Promessa cumprida! A Direção premiou ${state.managerOrPlayerName} com €500 e +12 Reputação.'
              : 'Promessa falhada: a Direção ficou desiludida com o desfecho da época.',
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

    // Ativar eliminatória da Taça Distrital nas jornadas 4, 8, 12 e 16
    CupRoundState? nextCup = provisionalState.tacaDistrital;
    if (nextCup != null &&
        !nextCup.eliminado &&
        !nextCup.campeaoTaca &&
        !seasonFinished &&
        (nextJornada == 4 ||
            nextJornada == 8 ||
            nextJornada == 12 ||
            nextJornada == 16)) {
      nextCup = nextCup.copyWith(eliminatoriaPendente: true);
    }

    // Gerar propostas de transferência para o Modo Jogador (Agente Desportivo melhora ofertas!)
    var nextOffers = provisionalState.propostasTransferencia;
    if (state.mode == GameMode.jogador &&
        !seasonFinished &&
        (nextJornada % (state.nivelAgente >= 2 ? 4 : 5) == 0 ||
            matchRating >= 8.0)) {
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
            salarioPorJogo: ((65 + _rng.nextInt(40)) * agentMult).round(),
          ),
        ];
      }
    }

    // Gerar convites de outros clubes para o Treinador quando a Reputação cresce!
    var nextManagerOffers = provisionalState.propostasTreinador;
    if (state.mode == GameMode.treinador &&
        !seasonFinished &&
        provisionalState.reputacao >= 40 &&
        (nextJornada % 6 == 0 || (won && provisionalState.reputacao >= 60))) {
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

    provisionalState = provisionalState.copyWith(
      despedido: despedido,
      tacaDistrital: nextCup,
      trofeus: nextTrofeus,
      historicoEpocas: nextSeasonHistory,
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
  }) {
    final cup = state.tacaDistrital;
    if (cup == null) return state;

    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    int premio = won
        ? (state.mode == GameMode.treinador ? 350 : 180)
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
    } else if (cup.faseIndex >= 3) {
      premio = state.mode == GameMode.treinador ? 1100 : 500;
      repDelta = 12;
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
      final others =
          state.equipas.where((t) => t.id != state.userTeamId).toList()
            ..shuffle(_rng);
      final nextOpp = others.isNotEmpty ? others.first : state.userTeam;
      updatedCup = CupRoundState(
        faseIndex: cup.faseIndex + 1,
        opponentTeamId: nextOpp.id,
        opponentTeamName: nextOpp.nome,
        opponentStrength: nextOpp.forcaBase + 2,
        isHome: _rng.nextBool(),
        eliminatoriaPendente: false,
      );
      logTitle = 'Passagem na Taça (${cup.faseNome})';
      logDetail =
          'Vitória sobre ${cup.opponentTeamName}! Próximo adversário: ${nextOpp.nome}.';
    }

    final updatedTeams = (userPlayerGoals > 0 || userPlayerAssists > 0)
        ? state.equipas.map((t) {
            if (t.id != state.userTeamId) return t;
            return t.copyWith(
              plantel: t.plantel.map((p) {
                if (p.id != state.userPlayerId) return p;
                return p.copyWith(
                  golos: p.golos + userPlayerGoals,
                  assistencias: p.assistencias + userPlayerAssists,
                  jogos: p.jogos + 1,
                );
              }).toList(),
            );
          }).toList()
        : state.equipas;

    return state.copyWith(
      dinheiro: state.dinheiro + premio,
      carreiraJogos: state.carreiraJogos + 1,
      carreiraVitorias: state.carreiraVitorias + (won ? 1 : 0),
      carreiraDerrotas: state.carreiraDerrotas + (won ? 0 : 1),
      carreiraGolosJogador: state.carreiraGolosJogador + userPlayerGoals,
      carreiraAssistenciasJogador:
          state.carreiraAssistenciasJogador + userPlayerAssists,
      relacaoAdeptos: state.relacaoAdeptos + (won ? 8 : -4),
      relacaoDirecao: state.relacaoDirecao + (won ? 6 : -3),
      reputacao: state.reputacao + repDelta,
      energiaPessoal: state.energiaPessoal - 10,
      equipas: updatedTeams,
      tacaDistrital: updatedCup,
      trofeus: nextTrofeus,
      manchetes: [
        'Taça Distrital: $logTitle ($userGoals-$oppGoals vs ${cup.opponentTeamName}).',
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
  }

  List<MarketListing> generateMarketListings(CareerState state) {
    final listings = <MarketListing>[];
    final rng = Random(state.epoca * 100 + state.jornadaAtual);
    final baseOvr = state.userTeam.forcaBase;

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
        contratoEpocas: 2,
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
    if (state.dinheiro < listing.preco) {
      return (state, 'Saldo insuficiente (€${listing.preco}).');
    }

    final newPlayer = listing.player.copyWith(
      titular: false,
      contratoEpocas: 2,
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
            contratoEpocas: p.contratoEpocas + 2,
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
      'Contrato de $renewedName renovado por +2 épocas!'
    );
  }

  (CareerState, String) acceptPlayerTransferOffer(
    CareerState state,
    PlayerTransferOffer offer,
  ) {
    final userP = state.userPlayer;
    if (userP == null) return (state, 'Sem jogador ativo.');

    final movedPlayer = userP.copyWith(
      titular: true,
      contratoEpocas: 2,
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
              'Prémio de assinatura €${offer.premioAssinatura} • €${offer.salarioPorJogo}/jogo.',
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

    final passiveBusiness =
        state.bensPessoais.contains('cafe_vila') ? 75 : 0;
    final loanPayment = state.dividaBanco > 0
        ? state.prestacaoJornada.clamp(0, state.dividaBanco)
        : 0;
    final nextDivida = (state.dividaBanco - loanPayment).clamp(0, 99999);

    final triggerScheduled = state.eventoAgendadoId != null &&
        state.eventoAgendadoJornada != null &&
        nextJornada >= state.eventoAgendadoJornada!;
    final nextDilemmaId = triggerScheduled
        ? state.eventoAgendadoId!
        : _pickRandomDilemma(
            state.mode,
            state.dilemaAtualId,
            activeEffects: state.efeitosAtivos,
          ).id;

    return state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + passiveBusiness - loanPayment,
      dividaBanco: nextDivida,
      prestacaoJornada: nextDivida == 0 ? 0 : state.prestacaoJornada,
      energiaPessoal: state.energiaPessoal + 15,
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
      dilemaAtualId: nextDilemmaId,
      clearEventoAgendado: triggerScheduled,
      equipas: updatedTeams,
      calendario: updatedFixtures,
      epocaTerminada: seasonFinished,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Jornada de Folga',
          detalhe: 'A equipa descansou e recuperou +15 de energia.',
        ),
        ...state.historico.take(119),
      ],
    );
  }

  CareerState startNextSeason(CareerState state) {
    final pos = state.posicaoAtual;
    final af = PortugalAfsData.findAssociation(state.associacaoId);
    int divIndex = af.divisoes.indexWhere((d) => d.id == state.divisaoId);
    if (divIndex == -1) divIndex = af.divisoes.length - 1;

    // divisoes está ordenada do topo (index 0 = tier 1) para a base (index N-1)
    String news;
    if (pos <= 2 && divIndex > 0) {
      divIndex -= 1;
      news =
          'SUBIDA DE DIVISÃO! Bem-vindo à ${af.divisoes[divIndex].nome} (${af.nome})!';
    } else if (pos >= state.equipas.length - 1 &&
        divIndex < af.divisoes.length - 1) {
      divIndex += 1;
      news =
          'Descida para a ${af.divisoes[divIndex].nome} (${af.nome}). Hora de reagir!';
    } else if (pos == 1 && divIndex == 0) {
      news = 'CAMPEÃO DISTRITAL da ${af.nome}! A defender o título!';
    } else {
      news = 'Nova época na ${af.divisoes[divIndex].nome} (${af.nome})!';
    }

    final targetDiv = af.divisoes[divIndex];
    final targetSeries = targetDiv.series.first;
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

    return state.copyWith(
      associacaoId: af.id,
      associacaoNome: af.nome,
      divisaoId: targetDiv.id,
      divisao: targetDiv.nome,
      serieId: targetSeries.id,
      serieNome: targetSeries.nome,
      rivalId: nextCupOpp.id,
      clearRelatorioAdversario: true,
      espiouEstaSemana: false,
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
      dilemaAtualId: _pickRandomDilemma(state.mode, null).id,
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
          detalhe: news,
        ),
        ...state.historico.take(119),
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
