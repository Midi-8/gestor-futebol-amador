import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/player.dart';
import '../models/team.dart';
import '../services/feedback_service.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/newspaper_frontpage_dialog.dart';
import '../widgets/penalty_shootout_widget.dart';
import '../widgets/pitch_minigame.dart';
import '../widgets/tactical_pitch_widget.dart';

class MatchScreen extends StatefulWidget {
  final CareerState state;
  final Fixture fixture;
  final bool isCupMatch;
  final bool isTacaPortugal;
  final String? cupStageName;
  final Team? overrideOpponentTeam;

  const MatchScreen({
    super.key,
    required this.state,
    required this.fixture,
    this.isCupMatch = false,
    this.isTacaPortugal = false,
    this.cupStageName,
    this.overrideOpponentTeam,
  });

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  final Random _rng = Random();
  final GameEngine _engine = GameEngine();

  Timer? _timer;
  int _minute = 0;
  int _homeGoals = 0;
  int _awayGoals = 0;
  int _userPlayerGoals = 0;
  int _userPlayerAssists = 0;
  int _userPlayerTackles = 0;
  double _rating = 6.5;

  late TacticStyle _tactic;
  late Formation _formation;
  late Map<String, List<double>> _customPositions;
  late final MatchWeather _weather;
  int _halfTimeBoost = 0;
  bool _pausedForMiniGame = false;
  bool _pausedForHalfTime = false;
  bool _pausedForCriticalDecision = false;
  bool _inPenaltyShootout = false;
  bool _criticalDecisionDone = false;
  int _lateBoost = 0;
  bool _finished = false;
  bool _fastSpeed = false;
  bool _pressDone = false;
  String? _pressFeedback;

  // Estatísticas ao vivo
  int _homeShots = 0;
  int _awayShots = 0;
  int _homeCorners = 0;
  int _awayCorners = 0;
  int _userPossession = 50;
  bool _fatigueWarned = false;
  bool _lateGameWarned = false;

  // Gestão de Jogo (Mini FM): substituições, cartões e fadiga ao vivo
  late List<Player> _onPitch;
  late List<Player> _bench;
  final Set<String> _playedPlayerIds = {};
  final Map<String, int> _subbedOutEnergies = {};
  final Set<String> _yellowCardIds = {};
  final Set<String> _redCardIds = {};
  int _subsUsed = 0;
  static const int _maxSubs = 5;
  bool _userPlayerUnavailable = false;

  MiniGameType? _activeMiniGameType;
  String _miniGameContext = '';
  final List<MatchEventLog> _logs = [];
  late final Set<int> _keyMinutes;
  MatchSummaryResult? _summary;
  CareerState? _cupFinalState;
  String? _cupHeadline;

  Team get _homeTeam {
    if (widget.overrideOpponentTeam != null &&
        widget.fixture.homeTeamId == widget.overrideOpponentTeam!.id) {
      return widget.overrideOpponentTeam!;
    }
    return widget.state.teamById(widget.fixture.homeTeamId);
  }

  Team get _awayTeam {
    if (widget.overrideOpponentTeam != null &&
        widget.fixture.awayTeamId == widget.overrideOpponentTeam!.id) {
      return widget.overrideOpponentTeam!;
    }
    return widget.state.teamById(widget.fixture.awayTeamId);
  }
  bool get _userIsHome => widget.fixture.homeTeamId == widget.state.userTeamId;

  @override
  void initState() {
    super.initState();
    _weather = MatchWeather.values[_rng.nextInt(MatchWeather.values.length)];
    _tactic = widget.state.tatica;
    _formation = widget.state.formacao;
    _customPositions = widget.state.posicoesTaticas
        .map((k, v) => MapEntry(k, List<double>.from(v)));
    final squad = widget.state.userTeam.plantel;
    _onPitch = squad.where((p) => p.titular && !p.estaIndisponivel).toList();
    _bench = squad.where((p) => !p.titular && !p.estaIndisponivel).toList();
    for (final p in _onPitch) {
      _playedPlayerIds.add(p.id);
    }

    _userPlayerUnavailable = widget.state.mode == GameMode.jogador &&
        (widget.state.userPlayer?.estaIndisponivel ?? false);

    if (_userPlayerUnavailable) {
      _fastSpeed = true;
      _keyMinutes = {};
    } else {
      _keyMinutes = widget.state.mode == GameMode.jogador
          ? {
              11 + _rng.nextInt(7),
              27 + _rng.nextInt(8),
              49 + _rng.nextInt(8),
              66 + _rng.nextInt(8),
              80 + _rng.nextInt(7),
            }
          : {
              14 + _rng.nextInt(9),
              33 + _rng.nextInt(9),
              56 + _rng.nextInt(10),
              77 + _rng.nextInt(9),
            };
    }
    final schedInfo = widget.isCupMatch
        ? MatchScheduleHelper.scheduleForCupRound(
            epoca: widget.state.epoca,
            triggerRound: widget.fixture.jornada,
            totalJornadas: widget.state.totalJornadas,
            faseIndex: widget.state.tacaDistrital?.faseIndex ?? 0,
          )
        : MatchScheduleHelper.scheduleForLeagueRound(
            epoca: widget.state.epoca,
            jornada: widget.fixture.jornada,
            totalJornadas: widget.state.totalJornadas,
            homeTeamId: widget.fixture.homeTeamId,
          );
    _logs.add(MatchEventLog(
      minuto: 0,
      texto: widget.isCupMatch
          ? '${schedInfo.labelCompleto} — Apito inicial da ${widget.cupStageName ?? "Taça Distrital"}! Campo: ${_homeTeam.pitchType.label} • Tempo: ${_weather.label}.'
          : '${schedInfo.labelCompleto} — Apito inicial em ${_homeTeam.cidade}! Campo: ${_homeTeam.pitchType.label} • Tempo: ${_weather.label}.',
    ));
    if (_userPlayerUnavailable) {
      _logs.insert(
        0,
        const MatchEventLog(
          minuto: 1,
          texto:
              'Estás indisponível (lesionado/suspenso) e acompanhas o jogo da bancada.',
        ),
      );
    }
    if (widget.state.planoPreJogo != 'equilibrado') {
      final planText = switch (widget.state.planoPreJogo) {
        'pressao_alta' => 'Pressão Alta (+ataque, +desgaste)',
        'bloco_baixo' => 'Bloco Baixo (+defesa, -desgaste)',
        'jogo_duro' => 'Jogo Duro (+força física, +risco de cartões)',
        _ => 'Equilibrado',
      };
      _logs.insert(
        0,
        MatchEventLog(minuto: 1, texto: 'Instrução pré-jogo ativa: $planText.'),
      );
    }
    _startTicker();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(
        Duration(milliseconds: _fastSpeed ? 90 : 220), (_) {
      if (_pausedForMiniGame ||
          _pausedForHalfTime ||
          _pausedForCriticalDecision ||
          _finished) {
        return;
      }
      _tickMinute();
    });
  }

  void _toggleSpeed() {
    setState(() => _fastSpeed = !_fastSpeed);
    _startTicker();
  }

  void _answerPress(
    String headline,
    int dDir,
    int dBal,
    int dAde,
    String feedback,
  ) {
    if (_pressDone || _summary == null) return;
    final updated = _engine.applyPressConference(
      state: _summary!.nextState,
      headline: headline,
      deltaDirecao: dDir,
      deltaBalneario: dBal,
      deltaAdeptos: dAde,
    );
    setState(() {
      _pressDone = true;
      _pressFeedback = feedback;
      _summary = MatchSummaryResult(
        nextState: updated,
        receitasTotais: _summary!.receitasTotais,
        detalhesFinanceiros: _summary!.detalhesFinanceiros,
        deltaDirecao: _summary!.deltaDirecao + dDir,
        deltaBalneario: _summary!.deltaBalneario + dBal,
        deltaAdeptos: _summary!.deltaAdeptos + dAde,
        lesaoNoticia: _summary!.lesaoNoticia,
        suspensaoNoticia: _summary!.suspensaoNoticia,
        bonusPatrocinador: _summary!.bonusPatrocinador,
      );
    });
  }

  /// Calcula o equilíbrio ofensivo/defensivo das posições personalizadas no relvado
  (int attackDelta, int oppDelta) _customPositionModifiers() {
    if (_onPitch.isEmpty) return (0, 0);
    final slots = _formation.defaultSlots;
    final ordered = List<Player>.from(_onPitch)
      ..sort((a, b) => a.posicao.index.compareTo(b.posicao.index));
    int attackers = 0;
    int defenders = 0;
    for (int i = 0; i < ordered.length; i++) {
      final p = ordered[i];
      final y = _customPositions[p.id] != null && _customPositions[p.id]!.length >= 2
          ? _customPositions[p.id]![1]
          : slots[i.clamp(0, slots.length - 1)].$2;
      if (y >= 0.83) continue; // GR
      if (y < 0.35) attackers++;
      if (y > 0.62) defenders++;
    }
    int attBonus = 0;
    int oppBonus = 0;
    if (attackers >= 3) {
      attBonus += (attackers - 2) * 2;
      oppBonus += (attackers - 2);
    }
    if (defenders >= 5) {
      oppBonus -= 3;
      attBonus -= 1;
    } else if (defenders <= 2) {
      oppBonus += 4;
    }
    return (attBonus.clamp(-4, 6), oppBonus.clamp(-4, 6));
  }

  Player? _pickByPos(PlayerPosition pos) {
    final list = _onPitch.where((p) => p.posicao == pos).toList();
    if (list.isNotEmpty) return list[_rng.nextInt(list.length)];
    return _onPitch.isNotEmpty ? _onPitch[_rng.nextInt(_onPitch.length)] : null;
  }

  void _addContextualCommentary(Team oppTeam, int userStrength, int oppStrength) {
    final userGoals = _userIsHome ? _homeGoals : _awayGoals;
    final oppGoals = _userIsHome ? _awayGoals : _homeGoals;

    // Aviso de cansaço real no plantel
    if (!_fatigueWarned && _minute >= 55 && widget.state.mode == GameMode.treinador) {
      final tired = _onPitch.where((p) => p.energia < 52).toList();
      if (tired.isNotEmpty) {
        _fatigueWarned = true;
        final p = tired.first;
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Fadiga visível: ${p.nome} está de rastos (${p.energia}% energia). Pensa em refrescar a equipa!',
          ),
        );
        return;
      }
    }

    // Clima de tensão nos últimos 10 minutos
    if (!_lateGameWarned && _minute >= 80) {
      _lateGameWarned = true;
      final diff = userGoals - oppGoals;
      final msg = diff == 1
          ? 'Últimos 10 minutos! Estás a vencer pela margem mínima — o ${oppTeam.nome} sobe as linhas todas!'
          : (diff == 0
              ? 'Reta final com tudo empatado ($userGoals-$oppGoals)! Quem marcar agora praticamente decide o jogo!'
              : (diff < 0
                  ? 'Entramos nos últimos 10 minutos em desvantagem! A equipa arrisca tudo no ataque!'
                  : 'Últimos minutos controlados! A bancada já celebra a vantagem confortável.'));
      _logs.insert(0, MatchEventLog(minuto: _minute, texto: msg));
      return;
    }

    final gk = _pickByPos(PlayerPosition.gr)?.nome ?? 'o guarda-redes';
    final def = _pickByPos(PlayerPosition.def)?.nome ?? 'a defesa';
    final med = _pickByPos(PlayerPosition.med)?.nome ?? 'o meio-campo';
    final ava = _pickByPos(PlayerPosition.ava)?.nome ?? 'o ponta de lança';

    final userDominates = _rng.nextDouble() <
        (0.50 + (userStrength - oppStrength) * 0.015).clamp(0.25, 0.78);

    if (userDominates) {
      final pick = _rng.nextInt(5);
      if (pick == 0) {
        if (_userIsHome) {
          _homeShots++;
        } else {
          _awayShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Quase! $ava recebeu de $med e disparou forte a rasar a barra da baliza do ${oppTeam.nome}!',
          ),
        );
      } else if (pick == 1) {
        if (_userIsHome) {
          _homeCorners++;
        } else {
          _awayCorners++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Pressão forte em ${_formation.label}! $med ganhou a segunda bola e conquistou canto perigoso.',
          ),
        );
      } else if (pick == 2) {
        if (_userIsHome) {
          _homeShots++;
        } else {
          _awayShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Grande defesa do guarda-redes do ${oppTeam.nome} a negar o golo a $ava!',
          ),
        );
      } else if (pick == 3) {
        final pitchNote = _homeTeam.pitchType == PitchType.peladoLama
            ? 'Mesmo com a lama pesada, $med está a ditar o ritmo no meio-campo.'
            : (widget.state.efeitosAtivos.contains('caldeirao_casa') && _userIsHome
                ? 'Bancada ao rubro! O ambiente em casa empurra ${widget.state.userTeam.nome} para a área adversária.'
                : '$med e $def trocam a bola com tranquilidade — a equipa controla o meio-campo.');
        _logs.insert(0, MatchEventLog(minuto: _minute, texto: pitchNote));
      } else {
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Corte providencial de $def a travar a saída rápida do ${oppTeam.nome}!',
          ),
        );
      }
    } else {
      final pick = _rng.nextInt(4);
      if (pick == 0) {
        if (_userIsHome) {
          _awayShots++;
        } else {
          _homeShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'ENORME DEFESA de $gk! O ${oppTeam.nome} rematou à queima-roupa mas $gk segurou o resultado!',
          ),
        );
      } else if (pick == 1) {
        if (_userIsHome) {
          _awayCorners++;
        } else {
          _homeCorners++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Susto na área! $def afastou para canto no limite perante a pressão do ${oppTeam.nome}.',
          ),
        );
      } else if (pick == 2) {
        if (_userIsHome) {
          _awayShots++;
        } else {
          _homeShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'Bola ao ferro! O ${oppTeam.nome} acertou no poste — aviso sério para a tua defesa!',
          ),
        );
      } else {
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'O ${oppTeam.nome} cresce no jogo e obriga $med a recuar para fechar espaços.',
          ),
        );
      }
    }
  }

  void _tickMinute() {
    final plano = widget.state.planoPreJogo;
    final declaracao = widget.state.declaracaoPreJogo;
    final fatigueStep =
        plano == 'pressao_alta' ? 3 : (plano == 'bloco_baixo' ? 1 : 2);
    final cardProb = (plano == 'jogo_duro' ? 0.038 : 0.018) +
        (declaracao == 'provocar' ? 0.008 : 0.0);

    setState(() {
      _minute++;
      // Desgaste progressivo de fadiga em campo
      if (_minute % 10 == 0) {
        _onPitch = _onPitch
            .map((p) => p.copyWith(energia: p.energia - fatigueStep))
            .toList();
      }
    });

    if (_minute == 45) {
      final ug = _userIsHome ? _homeGoals : _awayGoals;
      final og = _userIsHome ? _awayGoals : _homeGoals;
      final statusMsg = ug > og
          ? 'Intervalo em vantagem ($ug-$og)! Manténs a postura ou seguras o resultado?'
          : (ug < og
              ? 'Intervalo em desvantagem ($ug-$og)! Hora de mexer na tática e acordar o balneário!'
              : 'Intervalo com empate ($ug-$og)! Tudo em aberto para a segunda parte.');
      setState(() {
        _pausedForHalfTime = true;
        _logs.insert(
          0,
          MatchEventLog(minuto: 45, texto: statusMsg),
        );
      });
      return;
    }

    if (_minute == 68 && !_criticalDecisionDone && !_userPlayerUnavailable) {
      setState(() {
        _criticalDecisionDone = true;
        _pausedForCriticalDecision = true;
        _logs.insert(
          0,
          const MatchEventLog(
            minuto: 68,
            texto:
                'MOMENTO CRÍTICO! Reta final à vista — toma uma decisão tática decisiva!',
          ),
        );
      });
      return;
    }

    if (_keyMinutes.contains(_minute)) {
      _launchMiniGame();
      return;
    }

    // Cartões amarelos / vermelhos aleatórios realistas
    if (_minute > 10 && _minute < 88 && _onPitch.isNotEmpty && _rng.nextDouble() < cardProb) {
      final candidate = _onPitch[_rng.nextInt(_onPitch.length)];
      if (!_redCardIds.contains(candidate.id)) {
        setState(() {
          if (_yellowCardIds.contains(candidate.id)) {
            _redCardIds.add(candidate.id);
            _onPitch.removeWhere((p) => p.id == candidate.id);
            _logs.insert(
              0,
              MatchEventLog(
                minuto: _minute,
                texto: 'CARTÃO VERMELHO! ${candidate.nome} viu o 2.º amarelo e foi expulso! Ficas reduzido a ${_onPitch.length} jogadores.',
              ),
            );
          } else {
            _yellowCardIds.add(candidate.id);
            _logs.insert(
              0,
              MatchEventLog(
                minuto: _minute,
                texto: 'Cartão amarelo para ${candidate.nome} por entrada dura a travar o adversário.',
              ),
            );
          }
        });
      }
    }

    final avgPitchEnergy = _onPitch.isEmpty
        ? 50
        : _onPitch.fold<int>(0, (s, p) => s + p.energia) ~/ _onPitch.length;
    final redPenalty = _redCardIds.length * 7;
    final energyBonus = ((avgPitchEnergy - 65) * 0.15).round();
    final caldeiraoBoost =
        (widget.state.efeitosAtivos.contains('caldeirao_casa') && _userIsHome)
            ? 3
            : 0;
    final adjuntoBoost =
        widget.state.efeitosAtivos.contains('adjunto_veterano') ? 2 : 0;
    final emChamasBoost = widget.state.emChamas ? 3 : 0;
    final captainBoost = (widget.state.capitaoId != null &&
            _onPitch.any((p) => p.id == widget.state.capitaoId))
        ? 2
        : 0;
    final planUserBoost =
        (plano == 'pressao_alta' || plano == 'jogo_duro') ? 3 : 0;
    final planOppDelta =
        plano == 'bloco_baixo' ? -3 : (plano == 'pressao_alta' ? 1 : 0);
    final oppTeamForDerby = _userIsHome ? _awayTeam : _homeTeam;
    final isDerby = oppTeamForDerby.id == widget.state.rivalId;
    final declUserBoost = switch (declaracao) {
      'confiante' => _userIsHome ? 2 : 0,
      'provocar' => isDerby ? 3 : 2,
      _ => 0,
    };
    final declOppDelta = declaracao == 'blindar' ? -2 : 0;
    final (posAttDelta, posOppDelta) = _customPositionModifiers();

    final homeAdvUser = _userIsHome ? 2 : -2;
    final rawBuffs = (widget.state.bonusProximoJogo +
            _halfTimeBoost +
            _lateBoost +
            energyBonus +
            caldeiraoBoost +
            adjuntoBoost +
            emChamasBoost +
            captainBoost +
            planUserBoost +
            declUserBoost +
            posAttDelta)
        .clamp(-8, 8);
    final userStrength = widget.state.userTeam.forcaEfetiva +
        homeAdvUser +
        rawBuffs -
        redPenalty +
        (_tactic == TacticStyle.ofensiva ? 3 : 0);
    final oppTeam = oppTeamForDerby;
    final oppHomeAdv = _userIsHome ? 0 : 2;
    final oppStrength = oppTeam.forcaEfetiva +
        oppHomeAdv +
        planOppDelta +
        declOppDelta +
        posOppDelta +
        (_tactic == TacticStyle.ofensiva
            ? 3
            : (_tactic == TacticStyle.defensiva ? -4 : 0));

    // Atualizar posse de bola realista
    if (_minute % 5 == 0) {
      final targetPoss = (50 + (userStrength - oppStrength) * 1.1).round().clamp(32, 68);
      setState(() {
        _userPossession =
            ((_userPossession * 2 + targetPoss + _rng.nextInt(5) - 2) / 3)
                .round()
                .clamp(30, 70);
      });
    }

    final userChance =
        (0.011 + (userStrength - oppStrength) * 0.0007).clamp(0.004, 0.028);
    final oppChance =
        (0.012 + (oppStrength - userStrength) * 0.0007).clamp(0.004, 0.030);

    final roll = _rng.nextDouble();
    if (roll < userChance) {
      FeedbackService.goal();
      final scorer = _pickScorer();
      final assister = _pickByPos(PlayerPosition.med);
      final assistTxt = (assister != null && assister.id != scorer?.id)
          ? ' após grande passe de ${assister.nome}'
          : '';
      setState(() {
        if (_userIsHome) {
          _homeGoals++;
          _homeShots++;
        } else {
          _awayGoals++;
          _awayShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'GOLO do ${widget.state.userTeam.nome}! ${scorer?.nome ?? "A equipa"} finalizou com classe$assistTxt!',
            isGoal: true,
            isUserTeam: true,
          ),
        );
      });
    } else if (roll < userChance + oppChance) {
      setState(() {
        if (_userIsHome) {
          _awayGoals++;
          _awayShots++;
        } else {
          _homeGoals++;
          _homeShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto:
                'GOLO do ${oppTeam.nome}! A bola entrou no canto inferior após falha na marcação.',
            isGoal: true,
            isUserTeam: false,
          ),
        );
      });
    } else if (_minute % 8 == 0 && _minute != 45 && _minute < 89) {
      setState(() => _addContextualCommentary(oppTeam, userStrength, oppStrength));
    }

    if (_minute >= 90) {
      _finishMatch();
    }
  }

  Player? _pickScorer() {
    final eligible = _onPitch.where((p) => p.posicao != PlayerPosition.gr).toList();
    if (eligible.isEmpty) return _onPitch.isNotEmpty ? _onPitch.first : null;
    int totalWeight = 0;
    final weights = <int>[];
    for (final p in eligible) {
      final w = switch (p.posicao) {
        PlayerPosition.ava => 65,
        PlayerPosition.med => 27,
        PlayerPosition.def => 8,
        PlayerPosition.gr => 0,
      };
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

  void _launchMiniGame() {
    final pos = widget.state.userPlayer?.posicao;
    final isPlayer = widget.state.mode == GameMode.jogador;
    final List<MiniGameType> pool;

    if (isPlayer && pos == PlayerPosition.gr) {
      // Guarda-Redes: foco em defesas decisivas e reposição
      pool = [
        MiniGameType.defesaGr,
        MiniGameType.defesaGr,
        MiniGameType.defesaGr,
        MiniGameType.defesaGr,
        MiniGameType.passe,
      ];
    } else if (isPlayer && pos == PlayerPosition.def) {
      // Defesa: foco em cortes, interceções e saída de bola; golo só raro em canto!
      pool = [
        MiniGameType.duelo,
        MiniGameType.duelo,
        MiniGameType.duelo,
        MiniGameType.duelo,
        MiniGameType.intercecao,
        MiniGameType.intercecao,
        MiniGameType.intercecao,
        MiniGameType.passe,
        MiniGameType.passe,
        MiniGameType.cabeceamento,
      ];
    } else if (isPlayer && pos == PlayerPosition.med) {
      // Médio: foco em assistências (passes/cantos), trabalho no meio-campo e poucos remates
      pool = [
        MiniGameType.passe,
        MiniGameType.passe,
        MiniGameType.passe,
        MiniGameType.passe,
        MiniGameType.canto,
        MiniGameType.canto,
        MiniGameType.intercecao,
        MiniGameType.intercecao,
        MiniGameType.duelo,
        MiniGameType.livre,
        MiniGameType.remate,
      ];
    } else if (isPlayer && pos == PlayerPosition.ava) {
      // Avançado: foco principal em golos (remate, 1v1, cabeceamento, voleio, drible)
      pool = [
        MiniGameType.remate,
        MiniGameType.remate,
        MiniGameType.remate,
        MiniGameType.umContraUm,
        MiniGameType.umContraUm,
        MiniGameType.cabeceamento,
        MiniGameType.volei,
        MiniGameType.drible,
        MiniGameType.penalti,
        MiniGameType.passe,
      ];
    } else {
      pool = MiniGameType.values;
    }

    final type = pool[_rng.nextInt(pool.length)];

    final ug = _userIsHome ? _homeGoals : _awayGoals;
    final og = _userIsHome ? _awayGoals : _homeGoals;
    final scoreNote = ug == og
        ? 'Com tudo empatado ($ug-$og), '
        : (ug < og ? 'A perder ($ug-$og), ' : 'A vencer ($ug-$og), ');
    final mate = _pickByPos(PlayerPosition.med)?.nome ?? 'o colega';

    String ctx;
    switch (type) {
      case MiniGameType.remate:
        ctx = '${scoreNote}bola sobra à entrada da área após jogada de $mate! Toca no canto da baliza!';
        break;
      case MiniGameType.livre:
        ctx = '${scoreNote}falta perigosa à entrada da área! Escolhe a curva e aponta para a baliza!';
        break;
      case MiniGameType.penalti:
        ctx = '${scoreNote}PENÁLTI a teu favor! Respira fundo e toca no canto onde queres bater!';
        break;
      case MiniGameType.canto:
        ctx = '${scoreNote}canto perigoso a favor! Cruza diretamente para a cabeça do colega amarelo!';
        break;
      case MiniGameType.drible:
        ctx = '${scoreNote}ficaste 1 contra 1 na ala! Escolhe o lado contrário ao defesa vermelho!';
        break;
      case MiniGameType.umContraUm:
        ctx = '$scoreNote$mate isolou-te na cara do golo! Aponta rápido antes do guarda-redes sair!';
        break;
      case MiniGameType.passe:
        ctx = '${scoreNote}o colega desmarcou-se nas costas da defesa! Toca no círculo amarelo para o isolar!';
        break;
      case MiniGameType.duelo:
        ctx = '${scoreNote}contra-ataque perigoso do adversário! Toca no relvado quando a barra estiver no verde!';
        break;
      case MiniGameType.cabeceamento:
        ctx = '${scoreNote}canto tenso ao primeiro poste! Cabeceia quando a barra passar na zona verde!';
        break;
      case MiniGameType.volei:
        ctx = '${scoreNote}bola alta a cair à entrada da área! Escolhe o canto para rematar de primeira no verde!';
        break;
      case MiniGameType.defesaGr:
        ctx = '${scoreNote}remate à queima-roupa do adversário! Lê a seta e mergulha para defender!';
        break;
      case MiniGameType.intercecao:
        ctx = '${scoreNote}o adversário procura linha de passe! Fecha o corredor iluminado a amarelo!';
        break;
    }

    setState(() {
      _pausedForMiniGame = true;
      _activeMiniGameType = type;
      _miniGameContext = ctx;
    });
  }

  void _onMiniGameComplete(MiniGameOutcome outcome) {
    setState(() {
      _pausedForMiniGame = false;
      _rating = (_rating + outcome.ratingDelta).clamp(4.0, 10.0);

      if (outcome.isTackle) {
        _userPlayerTackles++;
      }

      if (outcome.isGoal) {
        if (_userIsHome) {
          _homeGoals++;
        } else {
          _awayGoals++;
        }
        if (outcome.isAssist) {
          _userPlayerAssists++;
        } else {
          _userPlayerGoals++;
        }
      } else if (_activeMiniGameType == MiniGameType.defesaGr && !outcome.success) {
        if (_userIsHome) {
          _awayGoals++;
          _awayShots++;
        } else {
          _homeGoals++;
          _homeShots++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto: 'GOLO adversário! Não conseguiste travar o remate à queima-roupa.',
            isGoal: true,
            isUserTeam: false,
          ),
        );
      } else if (_activeMiniGameType == MiniGameType.duelo && !outcome.success) {
        if (_rng.nextDouble() < 0.45) {
          if (_userIsHome) {
            _awayGoals++;
          } else {
            _homeGoals++;
          }
          _logs.insert(
            0,
            MatchEventLog(
              minuto: _minute,
              texto: 'O adversário aproveitou a falha no corte e marcou!',
              isGoal: true,
              isUserTeam: false,
            ),
          );
        }
      }

      _logs.insert(
        0,
        MatchEventLog(
          minuto: _minute,
          texto: '${outcome.headline} ${outcome.detail}',
          isGoal: outcome.isGoal,
          isUserTeam: outcome.isGoal,
        ),
      );
      _activeMiniGameType = null;
    });
  }

  void _chooseCriticalDecision(String label, int boost, TacticStyle? nextTactic) {
    setState(() {
      _lateBoost = boost;
      if (nextTactic != null) _tactic = nextTactic;
      _pausedForCriticalDecision = false;
      _logs.insert(
        0,
        MatchEventLog(
          minuto: _minute,
          texto: 'Decisão crítica (68\'): $label',
        ),
      );
    });
  }

  void _chooseHalfTimeTalk(String label, int boost) {
    setState(() {
      _halfTimeBoost = boost;
      _pausedForHalfTime = false;
      _logs.insert(
        0,
        MatchEventLog(
          minuto: 46,
          texto: 'Palestra ao intervalo: $label',
        ),
      );
    });
  }

  Future<void> _openLiveTacticsSheet() async {
    final wasPaused = _pausedForMiniGame || _pausedForHalfTime;
    setState(() => _pausedForMiniGame = true);
    String? swapSel;

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Tática & Posições ao Vivo',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                        ),
                        const Spacer(),
                        if (_customPositions.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              setState(() => _customPositions.clear());
                              setModalState(() {});
                            },
                            child: const Text('Alinhar'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: Formation.values.map((f) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(f.label),
                              selected: _formation == f,
                              onSelected: (_) {
                                setState(() {
                                  _formation = f;
                                  _customPositions.clear();
                                  _logs.insert(
                                    0,
                                    MatchEventLog(
                                      minuto: _minute,
                                      texto:
                                          'Alteração tática no banco: a equipa muda para ${f.label}!',
                                    ),
                                  );
                                });
                                setModalState(() {});
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TacticalPitchWidget(
                      formation: _formation,
                      starters: _onPitch,
                      customPositions: _customPositions,
                      selectedPlayerId: swapSel,
                      onPlayerTap: (p) {
                        if (swapSel == null) {
                          setModalState(() => swapSel = p.id);
                        } else if (swapSel == p.id) {
                          setModalState(() => swapSel = null);
                        } else {
                          final aId = swapSel!;
                          final bId = p.id;
                          setState(() {
                            final posA = _customPositions[aId];
                            final posB = _customPositions[bId];
                            if (posA != null) {
                              _customPositions[bId] = posA;
                            } else {
                              _customPositions.remove(bId);
                            }
                            if (posB != null) {
                              _customPositions[aId] = posB;
                            } else {
                              _customPositions.remove(aId);
                            }
                            final iA = _onPitch.indexWhere((x) => x.id == aId);
                            final iB = _onPitch.indexWhere((x) => x.id == bId);
                            if (iA != -1 && iB != -1) {
                              final tmp = _onPitch[iA];
                              _onPitch[iA] = _onPitch[iB];
                              _onPitch[iB] = tmp;
                            }
                          });
                          setModalState(() => swapSel = null);
                        }
                      },
                      onPlayerMoved: (id, x, y) {
                        setState(() {
                          _customPositions[id] = [x, y];
                        });
                        setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Arrasta qualquer jogador para o posicionar onde quiseres, ou toca em 2 para trocar.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text(
                          'APLICAR E RETOMAR JOGO',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!wasPaused && mounted) {
      setState(() => _pausedForMiniGame = false);
    }
  }

  Future<void> _openSubstitutionsSheet() async {
    if (_subsUsed >= _maxSubs || _bench.isEmpty) return;
    final wasPaused = _pausedForMiniGame || _pausedForHalfTime;
    setState(() => _pausedForMiniGame = true);

    Player? selectedOut;
    Player? selectedIn;

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Substituições ($_subsUsed/$_maxSubs)',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text('1. Quem sai de campo?',
                        style: TextStyle(
                            color: AppColors.inkSecondary, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 130,
                      child: ListView(
                        children: _onPitch.map((p) {
                          final isSelected = selectedOut?.id == p.id;
                          final booked = _yellowCardIds.contains(p.id);
                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            selectedTileColor: AppColors.redSoft,
                            title: Text(
                              '${p.posicao.shortLabel} • ${p.nome}${booked ? " (Amarelo)" : ""}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                            trailing: Text(
                              'Energia ${p.energia}%',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.energia < 55
                                    ? AppColors.red
                                    : AppColors.inkSecondary,
                              ),
                            ),
                            onTap: () => setModalState(() => selectedOut = p),
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(color: AppColors.border),
                    const Text('2. Quem entra do banco?',
                        style: TextStyle(
                            color: AppColors.inkSecondary, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 120,
                      child: ListView(
                        children: _bench.map((p) {
                          final isSelected = selectedIn?.id == p.id;
                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            selectedTileColor: AppColors.greenSoft,
                            title: Text(
                              '${p.posicao.shortLabel} • ${p.nome} (OVR ${p.overall})',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                            trailing: Text(
                              'Energia ${p.energia}%',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onTap: () => setModalState(() => selectedIn = p),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: (selectedOut != null && selectedIn != null)
                            ? () {
                                setState(() {
                                  _subbedOutEnergies[selectedOut!.id] =
                                      selectedOut!.energia;
                                  _onPitch.removeWhere(
                                      (p) => p.id == selectedOut!.id);
                                  _bench.removeWhere(
                                      (p) => p.id == selectedIn!.id);
                                  _onPitch.add(selectedIn!);
                                  _playedPlayerIds.add(selectedIn!.id);
                                  _subsUsed++;
                                  _logs.insert(
                                    0,
                                    MatchEventLog(
                                      minuto: _minute,
                                      texto:
                                          'Substituição: entra ${selectedIn!.nome}, sai ${selectedOut!.nome}.',
                                    ),
                                  );
                                });
                                Navigator.of(ctx).pop();
                              }
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('CONFIRMAR SUBSTITUIÇÃO',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!wasPaused && mounted) {
      setState(() => _pausedForMiniGame = false);
    }
  }

  void _completeKnockoutResult({required bool won, String? penNote}) {
    final nextState = widget.isTacaPortugal
        ? _engine.finalizeTacaPortugalMatch(
            state: widget.state.copyWith(
              tatica: _tactic,
              formacao: _formation,
              posicoesTaticas: _customPositions,
            ),
            won: won,
            userGoals: _userIsHome ? _homeGoals : _awayGoals,
            oppGoals: _userIsHome ? _awayGoals : _homeGoals,
            matchRating: _rating,
            userPlayerGoals: _userPlayerGoals,
            userPlayerAssists: _userPlayerAssists,
            userPlayerTackles: _userPlayerTackles,
          )
        : _engine.finalizeCupMatch(
            state: widget.state.copyWith(
              tatica: _tactic,
              formacao: _formation,
              posicoesTaticas: _customPositions,
            ),
            won: won,
            userGoals: _userIsHome ? _homeGoals : _awayGoals,
            oppGoals: _userIsHome ? _awayGoals : _homeGoals,
            matchRating: _rating,
            userPlayerGoals: _userPlayerGoals,
            userPlayerAssists: _userPlayerAssists,
            userPlayerTackles: _userPlayerTackles,
          );
    setState(() {
      _inPenaltyShootout = false;
      _finished = true;
      _cupFinalState = nextState;
      _cupHeadline = won
          ? (penNote ??
              (widget.isTacaPortugal
                  ? 'TOMBA-GIGANTES! Eliminaste um clube da 1.ª Liga na Taça de Portugal!'
                  : 'Vitória na Taça Distrital! Avanças para a próxima fase!'))
          : (penNote ??
              (widget.isTacaPortugal
                  ? 'Eliminado de cabeça erguida na Taça de Portugal!'
                  : 'Eliminado da Taça Distrital.'));
      _logs.insert(
        0,
        MatchEventLog(
          minuto: 90,
          texto: _cupHeadline!,
        ),
      );
    });
  }

  void _finishMatch() {
    _timer?.cancel();
    FeedbackService.whistle();

    if (widget.isCupMatch || widget.isTacaPortugal) {
      // Em caso de empate na Taça, abrir Desempate Interativo 5 a 5!
      if (_homeGoals == _awayGoals) {
        setState(() {
          _inPenaltyShootout = true;
          _logs.insert(
            0,
            const MatchEventLog(
              minuto: 90,
              texto:
                  'EMPATE NOS 90 MINUTOS! Tudo decidido no Desempate por Grandes Penalidades!',
            ),
          );
        });
        return;
      }
      final userGoals = _userIsHome ? _homeGoals : _awayGoals;
      final oppGoals = _userIsHome ? _awayGoals : _homeGoals;
      _completeKnockoutResult(won: userGoals > oppGoals);
      return;
    }

    final finalEnergies = <String, int>{..._subbedOutEnergies};
    for (final p in _onPitch) {
      finalEnergies[p.id] = p.energia;
    }

    final result = _engine.finalizeRound(
      state: widget.state.copyWith(
        tatica: _tactic,
        formacao: _formation,
        posicoesTaticas: _customPositions,
      ),
      userFixture: widget.fixture,
      homeGoals: _homeGoals,
      awayGoals: _awayGoals,
      userPlayerGoals: _userPlayerGoals,
      userPlayerAssists: _userPlayerAssists,
      userPlayerTackles: _userPlayerTackles,
      matchRating: _rating,
      yellowCardPlayerIds: _yellowCardIds,
      redCardPlayerIds: _redCardIds,
      finalPitchEnergies: finalEnergies,
      playedPlayerIds: _playedPlayerIds,
    );
    setState(() {
      _finished = true;
      _summary = result;
      _logs.insert(
        0,
        MatchEventLog(
          minuto: 90,
          texto:
              'Fim do jogo! ${_homeTeam.sigla} $_homeGoals - $_awayGoals ${_awayTeam.sigla}',
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final skillLevel = widget.state.mode == GameMode.jogador
        ? (widget.state.userPlayer?.overall ?? 62)
        : widget.state.userTeam.forcaEfetiva;

    return PopScope(
      canPop: _finished,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(widget.isCupMatch
              ? (widget.cupStageName ?? 'Taça Distrital')
              : 'Jornada ${widget.fixture.jornada} • Dia de Jogo'),
          backgroundColor: AppColors.surface,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.border),
          ),
          actions: [
            if (!_finished)
              TextButton(
                onPressed: _toggleSpeed,
                child: Text(
                  _fastSpeed ? '2x' : '1x',
                  style: TextStyle(
                    color: _fastSpeed ? AppColors.amber : AppColors.inkSecondary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text(
                  'Nota ${_rating.toStringAsFixed(1)}',
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              // Bloqueia o scroll durante os mini-jogos para jogar facilmente com o dedo no telemóvel
              physics: _pausedForMiniGame
                  ? const NeverScrollableScrollPhysics()
                  : null,
              padding: const EdgeInsets.all(16),
              children: [
                // Placar
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Color(_homeTeam.corPrimaria),
                                  child: Text(
                                    _homeTeam.sigla,
                                    style: TextStyle(
                                      color: Color(_homeTeam.corSecundaria),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _homeTeam.nome,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                '$_homeGoals - $_awayGoals',
                                style: const TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.ink,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _finished
                                      ? AppColors.surfaceMuted
                                      : AppColors.greenSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  _finished ? 'FINAL' : "$_minute'",
                                  style: TextStyle(
                                    color: _finished
                                        ? AppColors.inkSecondary
                                        : AppColors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      switch (_weather) {
                                        MatchWeather.sol => Icons.wb_sunny,
                                        MatchWeather.chuva => Icons.water_drop,
                                        MatchWeather.vento => Icons.air,
                                        MatchWeather.noiteFria =>
                                          Icons.nights_stay,
                                      },
                                      size: 11.5,
                                      color: AppColors.inkSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _weather.label,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.inkSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Color(_awayTeam.corPrimaria),
                                  child: Text(
                                    _awayTeam.sigla,
                                    style: TextStyle(
                                      color: Color(_awayTeam.corSecundaria),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _awayTeam.nome,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (_minute / 90).clamp(0.0, 1.0),
                        backgroundColor: AppColors.surfaceMuted,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.green),
                      ),
                      const SizedBox(height: 10),
                      // Estatísticas ao vivo
                      Builder(builder: (context) {
                        final avgEnergy = _onPitch.isEmpty
                            ? 0
                            : _onPitch.fold<int>(0, (s, p) => s + p.energia) ~/
                                _onPitch.length;
                        final homePoss = _userIsHome
                            ? _userPossession
                            : (100 - _userPossession);
                        final awayPoss = 100 - homePoss;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _LiveStatItem(
                                label: 'Posse',
                                value: '$homePoss% - $awayPoss%',
                              ),
                              _LiveStatItem(
                                label: 'Remates',
                                value: '$_homeShots - $_awayShots',
                              ),
                              _LiveStatItem(
                                label: 'Cantos',
                                value: '$_homeCorners - $_awayCorners',
                              ),
                              _LiveStatItem(
                                label: 'Energia 11',
                                value: '$avgEnergy%',
                              ),
                            ],
                          ),
                        );
                      }),
                      if (_yellowCardIds.isNotEmpty || _redCardIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_yellowCardIds.isNotEmpty)
                              Text(
                                'Amarelos: ${_yellowCardIds.length}',
                                style: const TextStyle(
                                  color: AppColors.amber,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (_yellowCardIds.isNotEmpty && _redCardIds.isNotEmpty)
                              const SizedBox(width: 12),
                            if (_redCardIds.isNotEmpty)
                              Text(
                                'Vermelhos: ${_redCardIds.length}',
                                style: const TextStyle(
                                  color: AppColors.red,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Controlo tático + Posições + Substituições em tempo real (Treinador)
                if (!_finished &&
                    !_pausedForMiniGame &&
                    !_pausedForHalfTime &&
                    widget.state.mode == GameMode.treinador) ...[
                  SegmentedButton<TacticStyle>(
                    segments: TacticStyle.values
                        .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                        .toList(),
                    selected: {_tactic},
                    onSelectionChanged: (v) => setState(() {
                      _tactic = v.first;
                      _logs.insert(
                        0,
                        MatchEventLog(
                          minuto: _minute,
                          texto:
                              'Instrução do banco: postura alterada para ${_tactic.label}.',
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openLiveTacticsSheet,
                          icon: const Icon(Icons.grid_view_outlined, size: 17),
                          label: Text(
                            'Posições (${_formation.label})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (_subsUsed < _maxSubs && _bench.isNotEmpty)
                              ? _openSubstitutionsSheet
                              : null,
                          icon: const Icon(Icons.swap_horiz, size: 18),
                          label: Text('Subs ($_subsUsed/$_maxSubs)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                // Mini-jogo 2D em campo
                if (_pausedForMiniGame && _activeMiniGameType != null) ...[
                  PitchMiniGame(
                    type: _activeMiniGameType!,
                    pitchType: _homeTeam.pitchType,
                    weather: _weather,
                    skillLevel: skillLevel,
                    difficulty: (0.48 +
                            (((_userIsHome ? _awayTeam : _homeTeam).forcaEfetiva -
                                    widget.state.userTeam.forcaEfetiva) *
                                0.025) +
                            (_userIsHome ? -0.05 : 0.08) +
                            (widget.isCupMatch ? 0.08 : 0.0))
                        .clamp(0.25, 0.95),
                    minuto: _minute,
                    contextText: _miniGameContext,
                    playerSkills: widget.state.habilidadesJogador,
                    onComplete: _onMiniGameComplete,
                  ),
                  const SizedBox(height: 14),
                ],

                // Momento Crítico aos 68'
                if (_pausedForCriticalDecision) ...[
                  Builder(builder: (context) {
                    final ug = _userIsHome ? _homeGoals : _awayGoals;
                    final og = _userIsHome ? _awayGoals : _homeGoals;
                    final leading = ug > og;
                    final isPlayer = widget.state.mode == GameMode.jogador;
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.ink, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.flash_on,
                                  color: AppColors.amber, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                isPlayer
                                    ? 'MOMENTO CRÍTICO (68\') — EM CAMPO'
                                    : 'MOMENTO CRÍTICO (68\')',
                                style: const TextStyle(
                                  color: AppColors.amber,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isPlayer
                                ? (leading
                                    ? 'Estás a vencer ($ug-$og) e as pernas começam a pesar! Como vais jogar os últimos 20 minutos?'
                                    : 'Faltam 20 minutos ($ug-$og)! Vais assumir o jogo ou guardar energia para um lance decisivo?')
                                : (leading
                                    ? 'Estás a vencer ($ug-$og) mas o adversário aperta! Qual é o teu plano para os últimos 20 minutos?'
                                    : 'Faltam 20 minutos ($ug-$og)! Como queres mexer com o destino do jogo?'),
                            style: const TextStyle(
                              color: AppColors.inkSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (isPlayer) ...[
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () {
                                  if (!leading) {
                                    _onPitch = _onPitch
                                        .map((p) => p.id == widget.state.userPlayerId
                                            ? p.copyWith(energia: p.energia - 6)
                                            : p)
                                        .toList();
                                  } else {
                                    _rating = (_rating + 0.2).clamp(4.0, 10.0);
                                  }
                                  _chooseCriticalDecision(
                                    leading
                                        ? 'Recuaste para ajudar a defesa e fechar espaços (+3 solidez)!'
                                        : 'Assumiste o jogo e pediste a bola em todos os ataques (+5 impacto, -6 energia)!',
                                    leading ? 3 : 5,
                                    null,
                                  );
                                },
                                child: Text(
                                  leading
                                      ? 'Recuar e ajudar a segurar a vantagem'
                                      : 'Assumir o jogo e dar tudo (-6 energia)',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () {
                                  _onPitch = _onPitch
                                      .map((p) => p.id == widget.state.userPlayerId
                                          ? p.copyWith(energia: p.energia + 6)
                                          : p)
                                      .toList();
                                  _chooseCriticalDecision(
                                    'Geriste o esforço para chegar fresco aos últimos minutos (+6 energia, +3 foco).',
                                    3,
                                    null,
                                  );
                                },
                                child: const Text(
                                  'Gerir fôlego para um sprint final (+6 energia)',
                                ),
                              ),
                            ),
                          ] else ...[
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => _chooseCriticalDecision(
                                  leading
                                      ? 'Fechar tudo atrás e segurar os 3 pontos!'
                                      : 'Tudo ao ataque! Central sobe para a área!',
                                  leading ? 3 : 5,
                                  leading
                                      ? TacticStyle.defensiva
                                      : TacticStyle.ofensiva,
                                ),
                                child: Text(
                                  leading
                                      ? 'Fechar linhas e segurar vantagem'
                                      : 'Lançar tudo no ataque (Risco Total)',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => _chooseCriticalDecision(
                                  'Jogar com cabeça fria e explorar contra-ataques cirúrgicos.',
                                  3,
                                  TacticStyle.equilibrada,
                                ),
                                child: const Text(
                                  'Controlar ritmo e apostar no contra-ataque',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                ],

                // Palestra ao Intervalo (Treinador) / Foco do Jogador (Jogador)
                if (_pausedForHalfTime) ...[
                  Builder(builder: (context) {
                    final isPlayer = widget.state.mode == GameMode.jogador;
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.amber, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined,
                                  color: AppColors.amber, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                isPlayer
                                    ? 'INTERVALO — A TUA POSTURA'
                                    : 'INTERVALO — DECISÃO NO BALNEÁRIO',
                                style: const TextStyle(
                                  color: AppColors.amber,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isPlayer
                                ? 'O mister terminou a palestra. Como vais abordar a segunda parte em campo?'
                                : 'Como queres abordar a segunda parte?',
                            style: const TextStyle(
                                color: AppColors.inkSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          if (isPlayer) ...[
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _onPitch = _onPitch
                                      .map((p) => p.id == widget.state.userPlayerId
                                          ? p.copyWith(energia: p.energia - 8)
                                          : p)
                                      .toList();
                                  _chooseHalfTimeTalk(
                                    'Entrar a matar! Pediste a bola em todos os lances (+5 rendimento, -8 energia).',
                                    5,
                                  );
                                },
                                icon: const Icon(
                                    Icons.local_fire_department_outlined,
                                    size: 18),
                                label: const Text(
                                    'Dar tudo e pedir a bola (+5, -8 energia)'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _onPitch = _onPitch
                                      .map((p) => p.id == widget.state.userPlayerId
                                          ? p.copyWith(energia: p.energia + 12)
                                          : p)
                                      .toList();
                                  _chooseHalfTimeTalk(
                                    'Hidrataste bem e geriste o esforço (+12 energia, +2 foco).',
                                    2,
                                  );
                                },
                                icon: const Icon(Icons.water_drop_outlined,
                                    size: 18),
                                label: const Text(
                                    'Recuperar fôlego e gerir esforço (+12 energia)'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _rating = (_rating + 0.3).clamp(4.0, 10.0);
                                  _chooseHalfTimeTalk(
                                    'Focaste-te em combinar com os colegas e ajudar na pressão (+4 equipa, +0.3 nota).',
                                    4,
                                  );
                                },
                                icon: const Icon(Icons.groups_outlined, size: 18),
                                label: const Text(
                                    'Jogar para a equipa e combinar (+0.3 nota)'),
                              ),
                            ),
                          ] else ...[
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _chooseHalfTimeTalk(
                                  'Motivar com confiança! (+4 moral na 2.ª parte)',
                                  4,
                                ),
                                icon: const Icon(
                                    Icons.local_fire_department_outlined,
                                    size: 18),
                                label: const Text('Motivar e pedir raça'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _chooseHalfTimeTalk(
                                  'Ajuste tático sereno (+3 organização)',
                                  3,
                                ),
                                icon: const Icon(Icons.assignment_outlined,
                                    size: 18),
                                label:
                                    const Text('Corrigir posicionamento tático'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _chooseHalfTimeTalk(
                                  'Dar um raspanete duro! (Alto risco)',
                                  _rng.nextBool() ? 6 : -3,
                                ),
                                icon:
                                    const Icon(Icons.campaign_outlined, size: 18),
                                label: const Text('Raspanete forte no balneário'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                ],

                // Desempate por Penáltis Interativo 5 a 5 (Taça)
                if (_inPenaltyShootout) ...[
                  PenaltyShootoutWidget(
                    userTeamName: widget.state.userTeam.nome,
                    oppTeamName: (_userIsHome ? _awayTeam : _homeTeam).nome,
                    hasSangueFrio: widget.state.habilidadesJogador
                        .contains('sangue_frio'),
                    onComplete: (userWon, uPens, oPens) {
                      _completeKnockoutResult(
                        won: userWon,
                        penNote: userWon
                            ? 'VITÓRIA NOS PENÁLTIS ($uPens-$oPens) após empate nos 90\'!'
                            : 'Eliminado nos penáltis ($uPens-$oPens) após empate nos 90\'.',
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                ],

                // Resumo Pós-Jogo (Taça / Taça de Portugal)
                if (_finished &&
                    (widget.isCupMatch || widget.isTacaPortugal) &&
                    _cupFinalState != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.greenTint,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.green),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isTacaPortugal
                              ? 'RESUMO DA TAÇA DE PORTUGAL'
                              : 'RESUMO DA TAÇA DISTRITAL',
                          style: const TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_cupHeadline ?? '',
                            style: const TextStyle(color: AppColors.ink)),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => NewspaperFrontpageDialog.show(
                              context,
                              editionTag: widget.isTacaPortugal
                                  ? 'Especial Taça de Portugal'
                                  : 'Especial Taça Distrital',
                              headline: _cupHeadline ?? 'Noite de Taça!',
                              subheadline:
                                  '${_homeTeam.nome} $_homeGoals - $_awayGoals ${_awayTeam.nome} • Nota ${_rating.toStringAsFixed(1)}',
                              scoreLine:
                                  '${_homeTeam.sigla} $_homeGoals - $_awayGoals ${_awayTeam.sigla}',
                              sideNotes: _cupFinalState!.manchetes,
                            ),
                            icon: const Icon(Icons.newspaper, size: 17),
                            label: const Text('Ver Capa do Jornal'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () =>
                                Navigator.of(context).pop(_cupFinalState),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              'CONTINUAR PARA O HUB',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Resumo Pós-Jogo (Campeonato)
                if (_finished &&
                    !widget.isCupMatch &&
                    !widget.isTacaPortugal &&
                    _summary != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.greenTint,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.green),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RESUMO DO JOGO',
                          style: TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '• Balanço financeiro: ${_summary!.receitasTotais >= 0 ? "+€${_summary!.receitasTotais}" : "-€${_summary!.receitasTotais.abs()}"}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (_summary!.detalhesFinanceiros.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          ..._summary!.detalhesFinanceiros.map(
                            (line) => Padding(
                              padding: const EdgeInsets.only(left: 10, bottom: 2),
                              child: Text(
                                '– $line',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                            '• Direção/Treinador: ${_fmtDelta(_summary!.deltaDirecao)}'),
                        Text(
                            '• Balneário/Colegas: ${_fmtDelta(_summary!.deltaBalneario)}'),
                        Text('• Adeptos: ${_fmtDelta(_summary!.deltaAdeptos)}'),
                        if (_summary!.lesaoNoticia != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Lesão: ${_summary!.lesaoNoticia}',
                            style: const TextStyle(
                              color: AppColors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_summary!.suspensaoNoticia != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Suspensão: ${_summary!.suspensaoNoticia}',
                            style: const TextStyle(
                              color: AppColors.amber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_summary!.bonusPatrocinador != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Bónus: ${_summary!.bonusPatrocinador}',
                            style: const TextStyle(
                              color: AppColors.amber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const Divider(height: 22, color: AppColors.border),
                        const Text(
                          'CONFERÊNCIA DE IMPRENSA (RÁDIO LOCAL)',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (_pressDone)
                          Text(
                            _pressFeedback ?? 'Declarações registadas.',
                            style: const TextStyle(
                                color: AppColors.inkSecondary, fontSize: 12.5),
                          )
                        else ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              OutlinedButton(
                                onPressed: () => _answerPress(
                                  '${widget.state.managerOrPlayerName}: "Este balneário é uma família!"',
                                  0,
                                  6,
                                  3,
                                  'Elogiaste o grupo (+6 Balneário, +3 Adeptos).',
                                ),
                                child: const Text('Elogiar o grupo'),
                              ),
                              OutlinedButton(
                                onPressed: () => _answerPress(
                                  '${widget.state.managerOrPlayerName} critica a arbitragem após o apito final.',
                                  -5,
                                  3,
                                  7,
                                  'A bancada aplaudiu, mas a direção não gostou (-5 Direção, +7 Adeptos).',
                                ),
                                child: const Text('Criticar arbitragem'),
                              ),
                              OutlinedButton(
                                onPressed: () => _answerPress(
                                  '${widget.state.managerOrPlayerName}: "Pés bem assentes no chão."',
                                  5,
                                  2,
                                  0,
                                  'Discurso sereno e profissional (+5 Direção, +2 Balneário).',
                                ),
                                child: const Text('Discurso sereno'),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => NewspaperFrontpageDialog.show(
                              context,
                              editionTag:
                                  'Jornada ${widget.fixture.jornada} • ${widget.state.divisao}',
                              headline: _summary!.nextState.manchetes.isNotEmpty
                                  ? _summary!.nextState.manchetes.first
                                  : '${_homeTeam.nome} $_homeGoals-$_awayGoals ${_awayTeam.nome}',
                              subheadline:
                                  'Nota ${_rating.toStringAsFixed(1)} • Posição atual: ${_summary!.nextState.posicaoAtual}.º lugar',
                              scoreLine:
                                  '${_homeTeam.sigla} $_homeGoals - $_awayGoals ${_awayTeam.sigla}',
                              sideNotes: _summary!.nextState.manchetes
                                  .skip(1)
                                  .toList(),
                            ),
                            icon: const Icon(Icons.newspaper, size: 17),
                            label: const Text('Ver Capa do Jornal Distrital'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () =>
                                Navigator.of(context).pop(_summary!.nextState),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              'CONTINUAR PARA O HUB',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Relato minuto-a-minuto
                const Text(
                  'Relato ao Vivo',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ..._logs.map((log) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: log.isGoal
                          ? (log.isUserTeam
                              ? AppColors.greenSoft
                              : AppColors.redSoft)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: log.isGoal
                            ? (log.isUserTeam ? AppColors.green : AppColors.red)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            "${log.minuto}'",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.inkMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            log.texto,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: log.isGoal
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _fmtDelta(int d) => d >= 0 ? '+$d' : '$d';
}

class _LiveStatItem extends StatelessWidget {
  final String label;
  final String value;

  const _LiveStatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
