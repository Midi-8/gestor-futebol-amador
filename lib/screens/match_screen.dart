import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/player.dart';
import '../models/team.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/pitch_minigame.dart';

class MatchScreen extends StatefulWidget {
  final CareerState state;
  final Fixture fixture;
  final bool isCupMatch;
  final String? cupStageName;

  const MatchScreen({
    super.key,
    required this.state,
    required this.fixture,
    this.isCupMatch = false,
    this.cupStageName,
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
  double _rating = 6.5;

  late TacticStyle _tactic;
  int _halfTimeBoost = 0;
  bool _pausedForMiniGame = false;
  bool _pausedForHalfTime = false;
  bool _finished = false;
  bool _fastSpeed = false;
  bool _pressDone = false;
  String? _pressFeedback;

  // Gestão de Jogo (Mini FM): substituições, cartões e fadiga ao vivo
  late List<Player> _onPitch;
  late List<Player> _bench;
  final Set<String> _yellowCardIds = {};
  final Set<String> _redCardIds = {};
  int _subsUsed = 0;
  static const int _maxSubs = 5;

  MiniGameType? _activeMiniGameType;
  String _miniGameContext = '';
  final List<MatchEventLog> _logs = [];
  late final Set<int> _keyMinutes;
  MatchSummaryResult? _summary;
  CareerState? _cupFinalState;
  String? _cupHeadline;

  Team get _homeTeam => widget.state.teamById(widget.fixture.homeTeamId);
  Team get _awayTeam => widget.state.teamById(widget.fixture.awayTeamId);
  bool get _userIsHome => widget.fixture.homeTeamId == widget.state.userTeamId;

  @override
  void initState() {
    super.initState();
    _tactic = widget.state.tatica;
    final squad = widget.state.userTeam.plantel;
    _onPitch = squad.where((p) => p.titular && !p.estaLesionado).toList();
    _bench = squad.where((p) => !p.titular && !p.estaLesionado).toList();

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
    _logs.add(MatchEventLog(
      minuto: 0,
      texto: widget.isCupMatch
          ? 'Apito inicial da ${widget.cupStageName ?? "Taça Distrital"}! Campo: ${_homeTeam.pitchType.label}.'
          : 'Apito inicial em ${_homeTeam.cidade}! Campo: ${_homeTeam.pitchType.label}.',
    ));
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
      if (_pausedForMiniGame || _pausedForHalfTime || _finished) return;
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
        deltaDirecao: _summary!.deltaDirecao + dDir,
        deltaBalneario: _summary!.deltaBalneario + dBal,
        deltaAdeptos: _summary!.deltaAdeptos + dAde,
        lesaoNoticia: _summary!.lesaoNoticia,
        bonusPatrocinador: _summary!.bonusPatrocinador,
      );
    });
  }

  void _tickMinute() {
    final plano = widget.state.planoPreJogo;
    final fatigueStep =
        plano == 'pressao_alta' ? 3 : (plano == 'bloco_baixo' ? 1 : 2);
    final cardProb = plano == 'jogo_duro' ? 0.038 : 0.018;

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
      setState(() {
        _pausedForHalfTime = true;
        _logs.insert(
          0,
          const MatchEventLog(
            minuto: 45,
            texto: 'Intervalo! Hora de ajustar a equipa no balneário.',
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
                texto: 'CARTÃO VERMELHO! ${candidate.nome} viu o 2.º amarelo e foi expulso!',
              ),
            );
          } else {
            _yellowCardIds.add(candidate.id);
            _logs.insert(
              0,
              MatchEventLog(
                minuto: _minute,
                texto: 'Cartão amarelo para ${candidate.nome} por entrada dura.',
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
    final planUserBoost =
        (plano == 'pressao_alta' || plano == 'jogo_duro') ? 3 : 0;
    final planOppDelta =
        plano == 'bloco_baixo' ? -3 : (plano == 'pressao_alta' ? 1 : 0);

    final userStrength = widget.state.userTeam.forcaEfetiva +
        widget.state.bonusProximoJogo +
        _halfTimeBoost +
        energyBonus +
        caldeiraoBoost +
        planUserBoost -
        redPenalty +
        (_tactic == TacticStyle.ofensiva ? 3 : 0);
    final oppTeam = _userIsHome ? _awayTeam : _homeTeam;
    final oppStrength = oppTeam.forcaEfetiva +
        planOppDelta +
        (_tactic == TacticStyle.ofensiva
            ? 3
            : (_tactic == TacticStyle.defensiva ? -4 : 0));

    final userChance =
        (0.011 + (userStrength - oppStrength) * 0.0007).clamp(0.004, 0.028);
    final oppChance =
        (0.012 + (oppStrength - userStrength) * 0.0007).clamp(0.004, 0.030);

    final roll = _rng.nextDouble();
    if (roll < userChance) {
      final scorer = _pickScorer();
      setState(() {
        if (_userIsHome) {
          _homeGoals++;
        } else {
          _awayGoals++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto: 'GOLO do ${widget.state.userTeam.nome}! Marcou ${scorer?.nome ?? "a equipa"}!',
            isGoal: true,
            isUserTeam: true,
          ),
        );
      });
    } else if (roll < userChance + oppChance) {
      setState(() {
        if (_userIsHome) {
          _awayGoals++;
        } else {
          _homeGoals++;
        }
        _logs.insert(
          0,
          MatchEventLog(
            minuto: _minute,
            texto: 'GOLO do ${oppTeam.nome}! A defesa ficou mal posicionada.',
            isGoal: true,
            isUserTeam: false,
          ),
        );
      });
    }

    if (_minute >= 90) {
      _finishMatch();
    }
  }

  Player? _pickScorer() {
    final attackers = _onPitch
        .where((p) => p.posicao == PlayerPosition.ava || p.posicao == PlayerPosition.med)
        .toList();
    if (attackers.isNotEmpty) {
      return attackers[_rng.nextInt(attackers.length)];
    }
    return _onPitch.isNotEmpty ? _onPitch.first : null;
  }

  void _launchMiniGame() {
    final pos = widget.state.userPlayer?.posicao;
    MiniGameType type;
    final r = _rng.nextDouble();

    if (r < 0.11) {
      type = MiniGameType.penalti;
    } else if (r < 0.24) {
      type = MiniGameType.livre;
    } else if (r < 0.37) {
      type = MiniGameType.canto;
    } else if (r < 0.50) {
      type = MiniGameType.drible;
    } else if (r < 0.63) {
      type = MiniGameType.umContraUm;
    } else if (widget.state.mode == GameMode.jogador && pos == PlayerPosition.def) {
      type = r < 0.85 ? MiniGameType.duelo : MiniGameType.passe;
    } else if (widget.state.mode == GameMode.jogador && pos == PlayerPosition.med) {
      type = r < 0.82 ? MiniGameType.passe : MiniGameType.remate;
    } else {
      type = r < 0.78
          ? MiniGameType.remate
          : (r < 0.90 ? MiniGameType.passe : MiniGameType.duelo);
    }

    String ctx;
    switch (type) {
      case MiniGameType.remate:
        ctx = 'Bola solta à entrada da área! Tens espaço para o remate!';
        break;
      case MiniGameType.livre:
        ctx = 'Falta perigosa à entrada da área! Coloca efeito para passar a barreira!';
        break;
      case MiniGameType.penalti:
        ctx = 'Penálti assinalado a teu favor! Frente a frente com o guarda-redes!';
        break;
      case MiniGameType.canto:
        ctx = 'Canto a favor! Coloca curva e cruza tenso para a cabeça do colega!';
        break;
      case MiniGameType.drible:
        ctx = 'Ficaste 1 contra 1 na ala! Lê o defesa e faz a finta para o lado aberto!';
        break;
      case MiniGameType.umContraUm:
        ctx = 'ISOLADO! O guarda-redes está a sair dos postes — finaliza com frieza!';
        break;
      case MiniGameType.passe:
        ctx = 'O teu colega desmarcou-se nas costas da defesa! Faz o passe!';
        break;
      case MiniGameType.duelo:
        ctx = 'Contra-ataque perigoso do adversário! Intervém no momento certo!';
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
                                  _onPitch.removeWhere(
                                      (p) => p.id == selectedOut!.id);
                                  _bench.removeWhere(
                                      (p) => p.id == selectedIn!.id);
                                  _onPitch.add(selectedIn!);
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

  void _finishMatch() {
    _timer?.cancel();

    if (widget.isCupMatch) {
      // Em caso de empate na Taça Distrital, decisão por grandes penalidades
      int h = _homeGoals;
      int a = _awayGoals;
      String? penNote;
      if (h == a) {
        final userWonPens = _rng.nextDouble() < (0.45 + (_rating - 6.0) * 0.08);
        if (_userIsHome) {
          if (userWonPens) {
            h++;
          } else {
            a++;
          }
        } else {
          if (userWonPens) {
            a++;
          } else {
            h++;
          }
        }
        penNote = userWonPens
            ? 'Vitória nos penáltis após empate nos 90 minutos!'
            : 'Eliminado nos penáltis após empate nos 90 minutos.';
      }
      final userGoals = _userIsHome ? h : a;
      final oppGoals = _userIsHome ? a : h;
      final won = userGoals > oppGoals;
      final nextState = _engine.finalizeCupMatch(
        state: widget.state.copyWith(tatica: _tactic),
        won: won,
        userGoals: _userIsHome ? _homeGoals : _awayGoals,
        oppGoals: _userIsHome ? _awayGoals : _homeGoals,
        matchRating: _rating,
      );
      setState(() {
        _finished = true;
        _cupFinalState = nextState;
        _cupHeadline = won
            ? (penNote ?? 'Vitória na Taça Distrital! Avanças para a próxima fase!')
            : (penNote ?? 'Eliminado da Taça Distrital.');
        _logs.insert(
          0,
          MatchEventLog(
            minuto: 90,
            texto: _cupHeadline!,
          ),
        );
      });
      return;
    }

    final result = _engine.finalizeRound(
      state: widget.state.copyWith(tatica: _tactic),
      userFixture: widget.fixture,
      homeGoals: _homeGoals,
      awayGoals: _awayGoals,
      userPlayerGoals: _userPlayerGoals,
      userPlayerAssists: _userPlayerAssists,
      matchRating: _rating,
      yellowCardPlayerIds: _yellowCardIds,
      redCardPlayerIds: _redCardIds,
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

                // Controlo tático + Substituições em tempo real (Treinador)
                if (!_finished &&
                    !_pausedForMiniGame &&
                    !_pausedForHalfTime &&
                    widget.state.mode == GameMode.treinador) ...[
                  SegmentedButton<TacticStyle>(
                    segments: TacticStyle.values
                        .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                        .toList(),
                    selected: {_tactic},
                    onSelectionChanged: (v) => setState(() => _tactic = v.first),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: (_subsUsed < _maxSubs && _bench.isNotEmpty)
                          ? _openSubstitutionsSheet
                          : null,
                      icon: const Icon(Icons.swap_horiz, size: 18),
                      label: Text('Substituições ($_subsUsed/$_maxSubs)'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Mini-jogo 2D em campo
                if (_pausedForMiniGame && _activeMiniGameType != null) ...[
                  PitchMiniGame(
                    type: _activeMiniGameType!,
                    pitchType: _homeTeam.pitchType,
                    skillLevel: skillLevel,
                    minuto: _minute,
                    contextText: _miniGameContext,
                    onComplete: _onMiniGameComplete,
                  ),
                  const SizedBox(height: 14),
                ],

                // Palestra ao Intervalo
                if (_pausedForHalfTime) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.amber, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.timer_outlined,
                                color: AppColors.amber, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'INTERVALO — DECISÃO NO BALNEÁRIO',
                              style: TextStyle(
                                color: AppColors.amber,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Como queres abordar a segunda parte?',
                          style: TextStyle(
                              color: AppColors.inkSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _chooseHalfTimeTalk(
                              'Motivar com confiança! (+4 moral na 2.ª parte)',
                              4,
                            ),
                            icon: const Icon(Icons.local_fire_department_outlined,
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
                            icon: const Icon(Icons.assignment_outlined, size: 18),
                            label: const Text('Corrigir posicionamento tático'),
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
                            icon: const Icon(Icons.campaign_outlined, size: 18),
                            label: const Text('Raspanete forte no balneário'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Resumo Pós-Jogo (Taça)
                if (_finished && widget.isCupMatch && _cupFinalState != null) ...[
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
                          'RESUMO DA TAÇA DISTRITAL',
                          style: TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_cupHeadline ?? '',
                            style: const TextStyle(color: AppColors.ink)),
                        const SizedBox(height: 14),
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
                if (_finished && !widget.isCupMatch && _summary != null) ...[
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
                        Text('• Receitas totais: +€${_summary!.receitasTotais}'),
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
                        const SizedBox(height: 14),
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
