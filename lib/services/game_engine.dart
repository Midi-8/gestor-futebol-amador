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
  final int deltaDirecao;
  final int deltaBalneario;
  final int deltaAdeptos;
  final String? lesaoNoticia;
  final String? bonusPatrocinador;

  const MatchSummaryResult({
    required this.nextState,
    required this.receitasTotais,
    required this.deltaDirecao,
    required this.deltaBalneario,
    required this.deltaAdeptos,
    this.lesaoNoticia,
    this.bonusPatrocinador,
  });
}

class GameEngine {
  final Random _rng;

  GameEngine({Random? rng}) : _rng = rng ?? Random();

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
            nome: name,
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

    return CareerState(
      mode: mode,
      managerOrPlayerName: name,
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
              ? '$name assumiu o comando técnico na ${af.nome} (${division.nome}).'
              : '$name juntou-se ao plantel na ${af.nome} (${division.nome}).',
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
        ...state.historico.take(24),
      ],
    );

    return (newState, summary);
  }

  (CareerState, String) applyDilemmaOption(
    CareerState state,
    DilemmaEvent event,
    DilemmaOption option,
  ) {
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
      efeitosAtivos: nextEffects,
      eventoAgendadoId: option.agendarEventoId ?? state.eventoAgendadoId,
      eventoAgendadoJornada: option.agendarEventoId != null
          ? state.jornadaAtual + option.agendarEmJornadas
          : state.eventoAgendadoJornada,
      equipas: updatedTeams,
      manchetes: option.ativarEfeito != null
          ? ['${event.titulo}: ${option.texto}', ...state.manchetes.take(7)]
          : state.manchetes,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: event.titulo,
          detalhe: '${option.texto} — $msg',
        ),
        ...state.historico.take(24),
      ],
    );

    return (nextState, msg);
  }

  (CareerState, String) setSeasonPromise(CareerState state, String promiseKey) {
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
          detalhe: '$label • Orçamento extra: +€$cashBonus.',
        ),
        ...state.historico.take(24),
      ],
    );
    return (next, 'Promessa registada: $label (+€$cashBonus)!');
  }

  CareerState toggleStarter(CareerState state, String playerId) {
    final team = state.userTeam;
    final target = team.plantel.firstWhere((p) => p.id == playerId);
    if (target.estaLesionado) return state;

    final currentStarters = team.plantel.where((p) => p.titular).length;
    if (!target.titular && currentStarters >= 11) {
      return state;
    }

    final updatedTeams = state.equipas.map((t) {
      if (t.id != state.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.id == playerId ? p.copyWith(titular: !p.titular) : p)
            .toList(),
      );
    }).toList();

    return state.copyWith(equipas: updatedTeams);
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
        ...state.historico.take(24),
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
          ...state.historico.take(24),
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
          ...state.historico.take(24),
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

    // Recalcular tabela e aplicar fadiga/lesões
    String? lesaoNoticia;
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
          if (p.estaLesionado) {
            return p.copyWith(
              lesaoJornadas: p.lesaoJornadas - 1,
              energia: p.energia + 14,
            );
          }

          int newInjury = 0;
          final injuryRate =
              state.efeitosAtivos.contains('staff_fisico') ? 0.11 : 0.25;
          final energyLoss =
              state.efeitosAtivos.contains('staff_fisico') ? 10 : 14;
          if (p.titular && p.energia < 38 && _rng.nextDouble() < injuryRate && lesaoNoticia == null) {
            newInjury = 2;
            lesaoNoticia = '${p.nome} lesionou-se por excesso de fadiga (2 jornadas).';
          }

          final isUserP = p.id == state.userPlayerId;
          final gotYellow = yellowCardPlayerIds.contains(p.id) ? 1 : 0;
          final gotRed = redCardPlayerIds.contains(p.id) ? 1 : 0;
          return p.copyWith(
            energia: p.titular ? p.energia - energyLoss : p.energia + 14,
            moral: p.moral + (won ? 5 : (drew ? 1 : -5)),
            jogos: p.titular ? p.jogos + 1 : p.jogos,
            golos: p.golos + (isUserP ? userPlayerGoals : 0),
            assistencias: p.assistencias + (isUserP ? userPlayerAssists : 0),
            amarelos: p.amarelos + gotYellow,
            vermelhos: p.vermelhos + gotRed,
            lesaoJornadas: newInjury,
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

    // Finanças e relações (Bilheteira, Bar do Clube, Streaming, Agente, Negócios e Prestação Bancária)
    final derby = isDerbyMatch(state, userFixture);
    final ticketMult = state.precoBilhete == 3
        ? 0.72
        : (state.precoBilhete == 8 ? 1.45 : 1.0);
    final bilheteiraBase =
        isHome ? ((120 + (state.relacaoAdeptos * 3)) * ticketMult).round() : 0;
    final barIncome = isHome && state.mode == GameMode.treinador
        ? (state.nivelBar == 1 ? 0 : (state.nivelBar == 2 ? 120 : 260))
        : 0;
    final streamingBonus =
        (isHome && state.efeitosAtivos.contains('streaming_local')) ? 110 : 0;
    final bilheteira =
        (derby ? bilheteiraBase * 2 : bilheteiraBase) + streamingBonus + barIncome;
    final agentBonus =
        state.mode == GameMode.jogador ? (state.nivelAgente - 1) * 40 : 0;
    final passiveBusiness =
        state.bensPessoais.contains('cafe_vila') ? 75 : 0;
    final premioResultado = (won
            ? (state.mode == GameMode.treinador ? 250 : 140)
            : (drew ? (state.mode == GameMode.treinador ? 100 : 60) : 25)) +
        agentBonus;
    final patrocinioValor = state.mode == GameMode.treinador
        ? (state.patrocinador?.valorPorJogo ?? 0)
        : ((state.patrocinador?.valorPorJogo ?? 0) ~/ 2);
    final loanPayment = state.dividaBanco > 0
        ? state.prestacaoJornada.clamp(0, state.dividaBanco)
        : 0;
    final nextDivida = (state.dividaBanco - loanPayment).clamp(0, 99999);
    final receitasTotais =
        bilheteira + premioResultado + patrocinioValor + passiveBusiness - loanPayment;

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

    var provisionalState = state.copyWith(
      jornadaAtual: nextJornada,
      dinheiro: state.dinheiro + receitasTotais,
      dividaBanco: nextDivida,
      prestacaoJornada: nextDivida == 0 ? 0 : state.prestacaoJornada,
      premioJogoAtivo: false,
      relacaoDirecao: state.relacaoDirecao + deltaDirecao,
      relacaoBalneario: state.relacaoBalneario + deltaBalneario,
      relacaoAdeptos: state.relacaoAdeptos + deltaAdeptos,
      reputacao: state.reputacao + (won ? 3 : (drew ? 0 : -2)),
      energiaPessoal: state.energiaPessoal -
          (state.efeitosAtivos.contains('staff_fisico') ? 9 : 12),
      moralGeral: state.moralGeral + (won ? 6 : (drew ? 1 : -6)),
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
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

    // Gerar propostas de transferência para o Modo Jogador quando está em boa forma
    var nextOffers = provisionalState.propostasTransferencia;
    if (state.mode == GameMode.jogador &&
        !seasonFinished &&
        (nextJornada % 5 == 0 || matchRating >= 8.2)) {
      final others = provisionalState.equipas
          .where((t) => t.id != state.userTeamId)
          .toList()
        ..shuffle(_rng);
      if (others.isNotEmpty) {
        final buyer = others.first;
        nextOffers = [
          PlayerTransferOffer(
            toTeamId: buyer.id,
            toTeamName: buyer.nome,
            divisaoNome: state.divisao,
            premioAssinatura: 250 + _rng.nextInt(350),
            salarioPorJogo: 60 + _rng.nextInt(45),
          ),
        ];
      }
    }

    // Prémios de fim de época e Sala de Troféus
    var nextTrofeus = List<TrophyRecord>.from(provisionalState.trofeus);
    if (seasonFinished) {
      if (provisionalState.posicaoAtual == 1) {
        nextTrofeus.insert(
          0,
          TrophyRecord(
            epoca: state.epoca,
            titulo: 'Campeão • ${state.divisao}',
            detalhe: '${state.userTeam.nome} (${state.associacaoNome})',
          ),
        );
      } else if (provisionalState.posicaoAtual == 2) {
        nextTrofeus.insert(
          0,
          TrophyRecord(
            epoca: state.epoca,
            titulo: 'Subida de Divisão',
            detalhe: '2.º lugar na ${state.divisao} (${state.associacaoNome})',
          ),
        );
      }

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

    provisionalState = provisionalState.copyWith(
      despedido: despedido,
      tacaDistrital: nextCup,
      trofeus: nextTrofeus,
      propostasTransferencia: nextOffers,
      manchetes: [
        'J${state.jornadaAtual}: ${state.userTeam.nome} $userGoals-$oppGoals ${oppTeam.nome}${derby ? " (Dérbi quente!)" : ""}',
        ...provisionalState.manchetes.take(7),
      ],
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: '$resultTag $userGoals-$oppGoals vs ${oppTeam.nome}',
          detalhe:
              'Nota ${matchRating.toStringAsFixed(1)} • +€$receitasTotais em receitas.',
        ),
        ...provisionalState.historico.take(24),
      ],
    );

    return MatchSummaryResult(
      nextState: provisionalState,
      receitasTotais: receitasTotais,
      deltaDirecao: deltaDirecao,
      deltaBalneario: deltaBalneario,
      deltaAdeptos: deltaAdeptos,
      lesaoNoticia: lesaoNoticia,
      bonusPatrocinador: bonusPatrocinador,
    );
  }

  CareerState finalizeCupMatch({
    required CareerState state,
    required bool won,
    required int userGoals,
    required int oppGoals,
    required double matchRating,
  }) {
    final cup = state.tacaDistrital;
    if (cup == null) return state;

    final nextTrofeus = List<TrophyRecord>.from(state.trofeus);
    int premio = won ? 350 : 80;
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
      premio = 1100;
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
          'Vitória na Final sobre ${cup.opponentTeamName}! Prémio de €1100.';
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

    return state.copyWith(
      dinheiro: state.dinheiro + premio,
      relacaoAdeptos: state.relacaoAdeptos + (won ? 8 : -4),
      relacaoDirecao: state.relacaoDirecao + (won ? 6 : -3),
      energiaPessoal: state.energiaPessoal - 10,
      tacaDistrital: updatedCup,
      trofeus: nextTrofeus,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: logTitle,
          detalhe: logDetail,
        ),
        ...state.historico.take(24),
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
        ...state.historico.take(24),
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
        ...state.historico.take(24),
      ],
    );

    return (next, 'Transferência concluída! Bem-vindo ao ${offer.toTeamName}!');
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
    return state.copyWith(
      jornadaAtual: seasonFinished ? state.jornadaAtual : state.jornadaAtual + 1,
      energiaPessoal: state.energiaPessoal + 15,
      treinoFeitoEstaSemana: false,
      dilemaResolvidoEstaSemana: false,
      dilemaAtualId: _pickRandomDilemma(state.mode, state.dilemaAtualId).id,
      equipas: updatedTeams,
      calendario: updatedFixtures,
      epocaTerminada: seasonFinished,
      historico: [
        CareerLogEntry(
          jornada: state.jornadaAtual,
          titulo: 'Jornada de Folga',
          detalhe: 'A equipa descansou e recuperou +15 de energia.',
        ),
        ...state.historico.take(24),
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
      epocaTerminada: false,
      despedido: false,
      historico: [
        CareerLogEntry(
          jornada: 1,
          titulo: 'Época ${state.epoca + 1}',
          detalhe: news,
        ),
        ...state.historico.take(24),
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
