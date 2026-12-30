import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../services/feedback_service.dart';
import '../theme/app_theme.dart';

class MiniGameOutcome {
  final bool success;
  final bool isGoal;
  final bool isAssist;
  final bool isTackle;
  final String headline;
  final String detail;
  final double ratingDelta;

  const MiniGameOutcome({
    required this.success,
    this.isGoal = false,
    this.isAssist = false,
    this.isTackle = false,
    required this.headline,
    required this.detail,
    required this.ratingDelta,
  });
}

class PitchMiniGame extends StatefulWidget {
  final MiniGameType type;
  final PitchType pitchType;
  final MatchWeather weather;
  final int skillLevel; // 40..95
  final double difficulty; // 0.0 (acessível) .. 1.0 (exigente), 0.5 = médio
  final int minuto;
  final String contextText;
  final List<String> playerSkills;
  final ValueChanged<MiniGameOutcome> onComplete;

  const PitchMiniGame({
    super.key,
    required this.type,
    required this.pitchType,
    this.weather = MatchWeather.sol,
    required this.skillLevel,
    this.difficulty = 0.5,
    required this.minuto,
    required this.contextText,
    this.playerSkills = const [],
    required this.onComplete,
  });

  @override
  State<PitchMiniGame> createState() => _PitchMiniGameState();
}

class _PitchMiniGameState extends State<PitchMiniGame>
    with TickerProviderStateMixin {
  late AnimationController _loopController;
  late AnimationController _ballController;
  late AnimationController _shakeController;
  double _shakeIntensity = 0.0;
  bool _impactFlash = false;
  int? _activePointerId;

  // Normalized coordinates (0..1)
  Offset _ballPos = const Offset(0.5, 0.80);
  double _ballScale = 1.0;

  // Direct finger aim point on pitch (normalized 0..1)
  Offset? _aimPoint;
  bool _shotTaken = false;
  bool _resolved = false;

  // Curva (-0.85 esq .. +0.85 dir) e Vento (-0.7 .. +0.7)
  double _swerve = 0.0;
  late final double _windX;
  late final int _windKmh;

  // Quadratic Bézier trajectory
  Offset _p0 = const Offset(0.5, 0.80);
  Offset _p1 = const Offset(0.5, 0.45);
  Offset _p2 = const Offset(0.5, 0.12);

  // Target for pass
  late final double _targetX;
  final double _targetY = 0.25;

  // Wall for free-kicks
  late final double _wallCenterX;
  final double _wallY = 0.48;

  // Penalty keeper dive
  double _penaltyKeeperTargetX = 0.5;
  double _penaltyKeeperX = 0.5;

  // Moving keeper / defender
  double _moverPhase = 0.0;
  double _timingPos = 0.0;

  // Novos minijogos (defesaGr / intercecao / cabeceamento / volei)
  late final int _gkShotLane; // 0 = Esq, 1 = Centro, 2 = Dir
  int? _chosenLane;

  String? _resultBanner;
  Color _resultColor = AppColors.green;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _targetX = 0.24 + rng.nextDouble() * 0.52;
    _gkShotLane = rng.nextInt(3);
    final rawWind = (widget.type == MiniGameType.penalti ||
            widget.type == MiniGameType.duelo ||
            widget.type == MiniGameType.drible ||
            widget.type == MiniGameType.defesaGr ||
            widget.type == MiniGameType.intercecao)
        ? 0.0
        : ((rng.nextDouble() * 2 - 1) * 0.55 * widget.weather.windMultiplier)
            .clamp(-0.92, 0.92);
    _windX = rawWind;
    _windKmh = (_windX.abs() * 24).round();

    if (widget.type == MiniGameType.penalti) {
      _ballPos = const Offset(0.5, 0.64);
      _wallCenterX = 0.5;
    } else if (widget.type == MiniGameType.livre) {
      final bx = 0.34 + rng.nextDouble() * 0.32;
      _ballPos = Offset(bx, 0.82);
      _wallCenterX = (bx + 0.5) / 2 + (bx < 0.5 ? -0.03 : 0.03);
    } else if (widget.type == MiniGameType.canto) {
      _ballPos = Offset(rng.nextBool() ? 0.10 : 0.90, 0.80);
      _wallCenterX = 0.5;
    } else if (widget.type == MiniGameType.umContraUm) {
      _ballPos = const Offset(0.5, 0.82);
      _wallCenterX = 0.5;
    } else {
      _ballPos = Offset(0.34 + rng.nextDouble() * 0.32, 0.80);
      _wallCenterX = 0.5;
    }
    _p0 = _ballPos;

    final hasSangueFrio = widget.playerSkills.contains('sangue_frio') &&
        (widget.type == MiniGameType.penalti ||
            widget.type == MiniGameType.umContraUm);
    final hasPeCanhao = widget.playerSkills.contains('pe_canhao');

    // Dificuldade média com variação realista entre tipos de lance
    // (livres, 1v1, voleios e interceções são mais exigentes; passes e penáltis mais controláveis)
    final baseMs = switch (widget.type) {
      MiniGameType.penalti => 2050,
      MiniGameType.passe || MiniGameType.canto => 1950,
      MiniGameType.remate || MiniGameType.duelo || MiniGameType.drible => 1680,
      MiniGameType.livre ||
      MiniGameType.umContraUm ||
      MiniGameType.cabeceamento ||
      MiniGameType.volei ||
      MiniGameType.intercecao ||
      MiniGameType.defesaGr => 1440,
    };
    final diffScale = (1.0 - (widget.difficulty.clamp(0.0, 1.0) - 0.5) * 0.24);
    final loopMs = ((hasSangueFrio ? baseMs * 1.28 : baseMs) * diffScale)
        .round()
        .clamp(1120, 2900);

    _loopController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: loopMs),
    )..addListener(() {
        setState(() {
          _moverPhase = _loopController.value;
          _timingPos = (sin(_loopController.value * 2 * pi) + 1) / 2;
        });
      });
    _loopController.repeat();

    _ballController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: hasPeCanhao ? 480 : 620),
    )..addListener(() {
        final t = Curves.easeOutCubic.transform(_ballController.value);
        final u = 1 - t;
        final pos = Offset(
          u * u * _p0.dx + 2 * u * t * _p1.dx + t * t * _p2.dx,
          u * u * _p0.dy + 2 * u * t * _p1.dy + t * t * _p2.dy,
        );
        setState(() {
          _ballPos = pos;
          _ballScale = 1.0 + sin(t * pi) * 0.38;
          if (widget.type == MiniGameType.penalti) {
            _penaltyKeeperX = 0.5 + (_penaltyKeeperTargetX - 0.5) * t;
          }
        });
        _checkMidFlightCollision();
      });
    _ballController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_resolved) {
        _finalizeBallOutcome();
      }
    });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
  }

  @override
  void dispose() {
    _loopController.dispose();
    _ballController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _triggerShake(double intensity) {
    _shakeIntensity = intensity;
    _shakeController.forward(from: 0);
  }

  double get _keeperX {
    if (widget.type == MiniGameType.penalti) {
      return _shotTaken
          ? _penaltyKeeperX
          : (0.5 + sin(_moverPhase * 2 * pi) * 0.04);
    }
    if (widget.type == MiniGameType.umContraUm) {
      return 0.5 + sin(_moverPhase * 2 * pi) * 0.09;
    }
    return 0.5 + sin(_moverPhase * 2 * pi) * 0.16;
  }

  double get _keeperY {
    if (widget.type == MiniGameType.umContraUm) {
      return 0.16 + ((sin(_moverPhase * 2 * pi - pi / 2) + 1) / 2) * 0.24;
    }
    return 0.14;
  }

  double get _cornerTargetX => 0.5 + sin(_moverPhase * 2 * pi) * 0.20;

  double get _defenderX => 0.5 + cos(_moverPhase * 2 * pi) * 0.24;

  bool get _isShootingType =>
      widget.type == MiniGameType.remate ||
      widget.type == MiniGameType.livre ||
      widget.type == MiniGameType.penalti ||
      widget.type == MiniGameType.umContraUm;

  bool get _isDirectAimType =>
      _isShootingType ||
      widget.type == MiniGameType.passe ||
      widget.type == MiniGameType.canto;

  PitchType get _effectivePitch {
    if (widget.weather == MatchWeather.chuva &&
        widget.pitchType == PitchType.relvaNatural) {
      return PitchType.relvaEncharcada;
    }
    return widget.pitchType;
  }

  (Offset, Offset) _computeTrajectoryToTarget(Offset aimNorm, {bool withJitter = false}) {
    final pitch = _effectivePitch;
    // Em remates, se o utilizador tocar na metade superior da área, direciona suavemente até à linha de baliza
    double endX = aimNorm.dx;
    double endY = aimNorm.dy;

    if (_isShootingType && endY <= 0.34) {
      endY = 0.09;
    }

    // Relva encharcada / lama trava passes rasteiros (atrito reduz alcance)
    if (widget.type == MiniGameType.passe && pitch.passFriction < 0.90) {
      final drag = 1.0 - pitch.passFriction; // ex: 0.18
      endX = _ballPos.dx + (endX - _ballPos.dx) * (1.0 - drag * 0.55);
      endY = _ballPos.dy + (endY - _ballPos.dy) * (1.0 - drag * 0.55);
    }

    // Efeito de vento suave + micro-ressalto irregular no pelado + erro consoante OVR
    final hasPeCanhao = widget.playerSkills.contains('pe_canhao');
    final hasTrivela = widget.playerSkills.contains('mestre_curva');
    final windDrift = _windX * (hasPeCanhao ? 0.02 : 0.05);
    final skillError =
        withJitter ? ((85 - widget.skillLevel) / 2200).clamp(0.0, 0.022) : 0.0;
    final terrainBounce =
        withJitter ? pitch.bounceJitter * (hasPeCanhao ? 0.45 : 1.0) : 0.0;
    final totalJitter = skillError + terrainBounce;
    final jitterX =
        withJitter ? (Random().nextDouble() * 2 - 1) * totalJitter : 0.0;
    final jitterY =
        withJitter && terrainBounce > 0.015
            ? (Random().nextDouble() * 2 - 1) * (terrainBounce * 0.65)
            : 0.0;

    // A curva faz a bola contornar pelo lado da curva e terminar perto do ponto apontado
    final finalEnd = Offset(
      (endX + windDrift + jitterX).clamp(0.06, 0.94),
      (endY + jitterY).clamp(0.07, 0.72),
    );

    final curveBend = _swerve * (hasTrivela ? 0.34 : 0.26);
    final ctrl = Offset(
      ((_ballPos.dx + finalEnd.dx) / 2 + curveBend).clamp(0.04, 0.96),
      ((_ballPos.dy + finalEnd.dy) / 2 - 0.04).clamp(0.06, 0.80),
    );
    return (ctrl, finalEnd);
  }

  void _updateAim(Offset localPos, Size size) {
    if (_shotTaken || !_isDirectAimType) return;
    final norm = Offset(
      (localPos.dx / size.width).clamp(0.06, 0.94),
      (localPos.dy / size.height).clamp(0.05, 0.74),
    );
    setState(() => _aimPoint = norm);
  }

  void _releaseKick() {
    if (_shotTaken || _aimPoint == null || !_isDirectAimType) return;
    FeedbackService.kick();
    final (ctrl, end) = _computeTrajectoryToTarget(_aimPoint!, withJitter: true);
    final rng = Random();
    if (widget.type == MiniGameType.penalti) {
      final choices = [0.33, 0.50, 0.67];
      _penaltyKeeperTargetX = choices[rng.nextInt(choices.length)];
    }

    // Hit-stop subtil de 42ms no momento exato do impacto do remate
    setState(() {
      _shotTaken = true;
      _impactFlash = true;
      _p0 = _ballPos;
      _p1 = ctrl;
      _p2 = end;
      _aimPoint = null;
    });

    Future.delayed(const Duration(milliseconds: 42), () {
      if (!mounted || _resolved) return;
      setState(() => _impactFlash = false);
      _ballController.forward(from: 0);
    });
  }

  void _checkMidFlightCollision() {
    if (_resolved) return;

    // Barreira nos livres diretos
    if (widget.type == MiniGameType.livre) {
      if ((_ballPos.dy - _wallY).abs() < 0.036 &&
          (_ballPos.dx - _wallCenterX).abs() < 0.125) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'NA BARREIRA!',
          detail: 'Toca em Curva Esq ou Curva Dir para contornar a barreira!',
          ratingDelta: -0.2,
        ));
        return;
      }
    }

    // Guarda-redes (remate, livre, penálti, 1v1) — dificuldade média-exigente
    if (_isShootingType) {
      final diffBonus = (widget.difficulty - 0.5) * 0.016;
      final reach = (widget.type == MiniGameType.penalti
              ? 0.094
              : (widget.type == MiniGameType.umContraUm ? 0.096 : 0.088)) +
          diffBonus;
      if ((_ballPos.dy - _keeperY).abs() < 0.052 &&
          (_ballPos.dx - _keeperX).abs() < reach) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'DEFESA DO GUARDA-REDES!',
          detail: 'O guardião atirou-se bem e travou o remate!',
          ratingDelta: -0.2,
        ));
      }
    } else if (widget.type == MiniGameType.passe) {
      if ((_ballPos.dy - 0.48).abs() < 0.046 &&
          (_ballPos.dx - _defenderX).abs() < 0.086) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'PASSE INTERCETADO!',
          detail: 'O defesa cortou a linha de passe. Usa curva ou espera ele abrir!',
          ratingDelta: -0.3,
        ));
      }
    }
  }

  void _finalizeBallOutcome() {
    if (_resolved) return;
    _resolved = true;

    if (_isShootingType) {
      final reachedGoalLine = _ballPos.dy <= 0.17;
      final hitPost = reachedGoalLine &&
          ((_ballPos.dx >= 0.24 && _ballPos.dx < 0.27) ||
              (_ballPos.dx > 0.73 && _ballPos.dx <= 0.76));
      final inGoalX = _ballPos.dx >= 0.27 && _ballPos.dx <= 0.73;

      if (hitPost) {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'AO POSTE!',
          detail: 'A bola embateu com estrondo no ferro e saiu!',
          ratingDelta: 0.1,
        ));
      } else if (inGoalX && reachedGoalLine) {
        final isFreeKick = widget.type == MiniGameType.livre;
        final is1v1 = widget.type == MiniGameType.umContraUm;
        _finish(MiniGameOutcome(
          success: true,
          isGoal: true,
          headline: isFreeKick
              ? 'GOLAÇO DE LIVRE!'
              : (is1v1 ? 'CLASSE NO 1 CONTRA 1!' : 'GOLO!'),
          detail: isFreeKick
              ? 'Curva perfeita a passar a barreira e morrer nas redes!'
              : (is1v1
                  ? 'Finalização fria para o canto fora do alcance do guarda-redes!'
                  : 'Remate colocado sem hipótese de defesa!'),
          ratingDelta: isFreeKick ? 1.6 : (is1v1 ? 1.5 : 1.4),
        ));
      } else if (!reachedGoalLine) {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'CURTO DEMAIS!',
          detail: 'Aponta diretamente dentro da baliza lá em cima!',
          ratingDelta: -0.2,
        ));
      } else {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'AO LADO!',
          detail: 'A bola passou a rasar o poste!',
          ratingDelta: -0.2,
        ));
      }
    } else if (widget.type == MiniGameType.canto) {
      final dist = (_ballPos - Offset(_cornerTargetX, 0.28)).distance;
      if (dist <= 0.155) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'GOLO DE CABEÇA!',
          detail: 'Cruzamento milimétrico na área e cabeceamento letal!',
          ratingDelta: 1.3,
        ));
      } else if (dist <= 0.24) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          headline: 'CRUZAMENTO PERIGOSO!',
          detail: 'A bola caiu na pequena área e obrigou a defesa a sofrer.',
          ratingDelta: 0.5,
        ));
      } else {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'ALÍVIO DA DEFESA!',
          detail: 'O central antecipou-se ao cruzamento.',
          ratingDelta: -0.2,
        ));
      }
    } else if (widget.type == MiniGameType.passe) {
      final dist = (_ballPos - Offset(_targetX, _targetY)).distance;
      if (dist <= 0.145) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'ASSISTÊNCIA — GOLO!',
          detail: 'Passe perfeito a isolar o colega na cara do golo!',
          ratingDelta: 1.2,
        ));
      } else if (dist <= 0.24) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          headline: 'BOM PASSE!',
          detail: 'A equipa manteve a posse e criou perigo na área.',
          ratingDelta: 0.5,
        ));
      } else {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'PASSE DESVIADO!',
          detail: 'Toca mesmo em cima do círculo amarelo do teu colega!',
          ratingDelta: -0.3,
        ));
      }
    }
  }

  void _triggerDuel() {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();

    final distFromCenter = (_timingPos - 0.5).abs();
    if (distFromCenter <= 0.13) {
      _finish(const MiniGameOutcome(
        success: true,
        isTackle: true,
        headline: 'CORTE LIMPO!',
        detail: 'Entrada exemplar na bola! Travaste o contra-ataque.',
        ratingDelta: 0.9,
      ));
    } else if (distFromCenter <= 0.24) {
      _finish(const MiniGameOutcome(
        success: true,
        isTackle: true,
        headline: 'ALÍVIO PARA FORA!',
        detail: 'Afastaste o perigo mesmo em cima da hora.',
        ratingDelta: 0.35,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'ULTRAPASSADO!',
        detail: 'O adversário passou e criou uma oportunidade perigosa!',
        ratingDelta: -0.6,
      ));
    }
  }

  void _triggerDribble(String side) {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();

    final defX = _defenderX;
    bool beatDefender = false;
    bool spectacular = false;

    if (side == 'esq' && defX > 0.46) {
      beatDefender = true;
      spectacular = defX > 0.56;
    } else if (side == 'dir' && defX < 0.54) {
      beatDefender = true;
      spectacular = defX < 0.44;
    } else if (side == 'tunel') {
      final chance = (0.40 + (widget.skillLevel - 55) * 0.01).clamp(0.30, 0.78);
      beatDefender = Random().nextDouble() < chance;
      spectacular = beatDefender;
    }

    if (beatDefender && spectacular) {
      _finish(const MiniGameOutcome(
        success: true,
        isGoal: true,
        headline: 'FINTA DE CRAQUE — GOLO!',
        detail: 'Deixaste o defesa pregado ao relvado e finalizaste com classe!',
        ratingDelta: 1.5,
      ));
    } else if (beatDefender) {
      _finish(const MiniGameOutcome(
        success: true,
        headline: 'DEFESA ULTRAPASSADO!',
        detail: 'Finta limpa a abrir espaço na ala!',
        ratingDelta: 0.7,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'DESARMADO!',
        detail: 'O defesa fechou esse lado! Escolhe sempre o lado contrário ao defesa.',
        ratingDelta: -0.4,
      ));
    }
  }

  int get _activePassLane {
    final s = (_moverPhase * 3).floor() % 3;
    return s;
  }

  void _triggerHeader() {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();
    FeedbackService.kick();

    final hasCabecaOuro = widget.playerSkills.contains('cabeca_ouro');
    final greenHalf = hasCabecaOuro ? 0.17 : 0.125;
    final dist = (_timingPos - 0.5).abs();
    if (dist <= greenHalf) {
      _finish(const MiniGameOutcome(
        success: true,
        isGoal: true,
        headline: 'GOLO DE CABEÇA!',
        detail: 'Salto imperial ao primeiro poste! Bola no ângulo!',
        ratingDelta: 0.9,
      ));
    } else if (dist <= greenHalf + 0.11) {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'À BARRA!',
        detail: 'Excelente impulsão, mas a bola raspou na trave!',
        ratingDelta: 0.1,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'POR CIMA!',
        detail: 'Espera o cursor entrar na zona verde antes de cabecear.',
        ratingDelta: -0.2,
      ));
    }
  }

  void _triggerVolley(int lane) {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();
    FeedbackService.kick();
    setState(() => _chosenLane = lane);

    final dist = (_timingPos - 0.5).abs();
    final keeperLane = _keeperX < 0.42 ? 0 : (_keeperX > 0.58 ? 2 : 1);
    if (dist <= 0.135 && lane != keeperLane) {
      _finish(const MiniGameOutcome(
        success: true,
        isGoal: true,
        headline: 'VOLEIO INCRÍVEL!',
        detail: 'Remate de primeira de levantar o estádio!',
        ratingDelta: 1.0,
      ));
    } else if (dist <= 0.20) {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'GRANDE DEFESA!',
        detail: 'Acertaste bem na bola, mas o guarda-redes adivinhou o canto!',
        ratingDelta: 0.1,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'BOLA NA BANCADA!',
        detail: 'Apanhaste o voleio fora de tempo. Usa a zona verde!',
        ratingDelta: -0.2,
      ));
    }
  }

  void _triggerKeeperDive(int lane) {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();
    FeedbackService.kick();
    setState(() => _chosenLane = lane);

    final hasMuralha = widget.playerSkills.contains('muralha');
    final saved = lane == _gkShotLane ||
        (hasMuralha && (lane - _gkShotLane).abs() == 1 && Random().nextDouble() < 0.45);
    if (saved) {
      _finish(const MiniGameOutcome(
        success: true,
        headline: 'DEFESA MONSTRUOSA!',
        detail: 'Voo espetacular a negar o golo certo ao adversário!',
        ratingDelta: 0.8,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'GOLO SOFRIDO!',
        detail: 'O avançado rematou para o lado oposto da tua queda.',
        ratingDelta: -0.5,
      ));
    }
  }

  void _triggerIntercept(int lane) {
    if (_resolved) return;
    _resolved = true;
    _loopController.stop();
    FeedbackService.kick();
    setState(() => _chosenLane = lane);

    if (lane == _activePassLane) {
      final scoresCounter = Random().nextDouble() < 0.18;
      _finish(MiniGameOutcome(
        success: true,
        isTackle: true,
        isAssist: scoresCounter,
        isGoal: scoresCounter,
        headline: scoresCounter
            ? 'CORTE E CONTRA-ATAQUE LETAL!'
            : 'INTERCEÇÃO DE OURO!',
        detail: scoresCounter
            ? 'Cortaste o passe e lançaste o contra-ataque para golo!'
            : 'Cortaste o ataque adversário e entregaste a bola limpa!',
        ratingDelta: scoresCounter ? 1.1 : 0.8,
      ));
    } else {
      _finish(const MiniGameOutcome(
        success: false,
        headline: 'PASSARAM A LINHA!',
        detail: 'Tenta fechar exatamente o corredor destacado a amarelo.',
        ratingDelta: -0.3,
      ));
    }
  }

  void _finish(MiniGameOutcome outcome) {
    final upper = outcome.headline.toUpperCase();
    final isPostHit = upper.contains('POSTE') || upper.contains('BARRA');
    final isBigSave = upper.contains('DEFESA');

    if (isPostHit) {
      FeedbackService.postHit();
      _triggerShake(9.0);
    } else if (outcome.isGoal) {
      FeedbackService.goal();
      _triggerShake(7.0);
    } else if (isBigSave) {
      FeedbackService.goal();
      _triggerShake(5.5);
    } else if (outcome.success) {
      FeedbackService.goal();
    } else {
      FeedbackService.miss();
    }
    setState(() {
      _resultBanner = outcome.headline;
      _resultColor = outcome.success ? AppColors.green : AppColors.red;
    });
    Future.delayed(const Duration(milliseconds: 950), () {
      if (mounted) widget.onComplete(outcome);
    });
  }

  @override
  Widget build(BuildContext context) {
    final showSwerve = _isDirectAimType && widget.type != MiniGameType.penalti;
    final preview =
        _aimPoint != null ? _computeTrajectoryToTarget(_aimPoint!) : null;
    String? activeSkillTag;
    if (widget.playerSkills.contains('sangue_frio') &&
        (widget.type == MiniGameType.penalti ||
            widget.type == MiniGameType.umContraUm)) {
      activeSkillTag = 'Sangue Frio Ativo';
    } else if (widget.playerSkills.contains('mestre_curva') &&
        (widget.type == MiniGameType.livre ||
            widget.type == MiniGameType.canto)) {
      activeSkillTag = 'Mestre da Trivela Ativo';
    } else if (widget.playerSkills.contains('pe_canhao') && _isShootingType) {
      activeSkillTag = 'Pé Canhão Ativo';
    } else if (widget.playerSkills.contains('cabeca_ouro') &&
        widget.type == MiniGameType.cabeceamento) {
      activeSkillTag = 'Cabeça de Ouro Ativo';
    } else if (widget.playerSkills.contains('muralha') &&
        widget.type == MiniGameType.defesaGr) {
      activeSkillTag = 'Muralha Ativo';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.green,
          width: 1.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  "${widget.minuto}' • ${widget.type.title}",
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const Spacer(),
              if (_windKmh > 2 && _isDirectAimType) ...[
                Icon(
                  _windX > 0 ? Icons.east : Icons.west,
                  size: 14,
                  color: AppColors.blue,
                ),
                const SizedBox(width: 3),
                Text(
                  'Vento $_windKmh km/h',
                  style: const TextStyle(color: AppColors.blue, fontSize: 11.5),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                _effectivePitch.label,
                style: TextStyle(
                  color: _effectivePitch.isPelado || _effectivePitch.isEncharcado
                      ? AppColors.amber
                      : AppColors.inkMuted,
                  fontSize: 11.5,
                  fontWeight: _effectivePitch.isPelado || _effectivePitch.isEncharcado
                      ? FontWeight.w700
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (activeSkillTag != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                activeSkillTag,
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          Text(
            widget.contextText,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 280.0;
              final size = Size(width, height);
              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) {
                  if (_activePointerId != null) return;
                  _activePointerId = e.pointer;
                  if (widget.type == MiniGameType.duelo) {
                    _triggerDuel();
                  } else if (widget.type == MiniGameType.cabeceamento) {
                    _triggerHeader();
                  } else {
                    _updateAim(e.localPosition, size);
                  }
                },
                onPointerMove: (e) {
                  if (e.pointer != _activePointerId) return;
                  _updateAim(e.localPosition, size);
                },
                onPointerUp: (e) {
                  if (e.pointer != _activePointerId) return;
                  _activePointerId = null;
                  _releaseKick();
                },
                onPointerCancel: (e) {
                  if (e.pointer == _activePointerId) _activePointerId = null;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Absorve arrasto vertical para impedir o ecrã de fazer scroll no telemóvel
                  onVerticalDragStart: (_) {},
                  onVerticalDragUpdate: (_) {},
                  onVerticalDragEnd: (_) {},
                  child: AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      final t = _shakeController.value;
                      final dx = _shakeController.isAnimating
                          ? sin(t * 5 * pi) * (1 - t) * _shakeIntensity
                          : 0.0;
                      final dy = _shakeController.isAnimating
                          ? cos(t * 4 * pi) * (1 - t) * (_shakeIntensity * 0.45)
                          : 0.0;
                      return Transform.translate(
                        offset: Offset(dx, dy),
                        child: child,
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          RepaintBoundary(
                            child: CustomPaint(
                              size: size,
                              painter: _PitchPainter(
                                type: widget.type,
                                pitchType: _effectivePitch,
                                ballPos: _ballPos,
                                ballScale: _ballScale,
                                keeperX: _keeperX,
                                keeperY: _keeperY,
                                defenderX: _defenderX,
                                wallCenterX: _wallCenterX,
                                wallY: _wallY,
                                targetPos: widget.type == MiniGameType.canto
                                    ? Offset(_cornerTargetX, 0.28)
                                    : Offset(_targetX, _targetY),
                                aimPoint: _aimPoint,
                                previewControl: preview?.$1,
                                previewEnd: preview?.$2,
                                isShootingType: _isShootingType,
                                gkShotLane: _gkShotLane,
                                activePassLane: _activePassLane,
                                chosenLane: _chosenLane,
                                windX: _windX,
                                windKmh: _windKmh,
                                impactFlash: _impactFlash,
                              ),
                            ),
                          ),
                          if (_resultBanner != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _resultColor.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Colors.black38, blurRadius: 12),
                                ],
                              ),
                              child: Text(
                                _resultBanner!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          // Botões grandes de curva fáceis de tocar com o polegar
          if (showSwerve && !_shotTaken) ...[
            Row(
              children: [
                Expanded(
                  child: _CurvePill(
                    label: 'Curva Esq',
                    selected: _swerve < -0.1,
                    onTap: () => setState(() => _swerve = -0.80),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _CurvePill(
                    label: 'Reto',
                    selected: _swerve.abs() <= 0.1,
                    onTap: () => setState(() => _swerve = 0.0),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _CurvePill(
                    label: 'Curva Dir',
                    selected: _swerve > 0.1,
                    onTap: () => setState(() => _swerve = 0.80),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (widget.type == MiniGameType.drible) ...[
            const Text(
              'Toca no lado aberto (contrário ao defesa vermelho)!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerDribble('esq'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Esquerda',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _resolved ? null : () => _triggerDribble('tunel'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Túnel',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerDribble('dir'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Direita',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ] else if (widget.type == MiniGameType.cabeceamento) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 22,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TimingBarPainter(position: _timingPos),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _resolved ? null : _triggerHeader,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.sports_soccer),
                label: const Text(
                  'CABECEAR NA ZONA VERDE',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ] else if (widget.type == MiniGameType.volei) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 20,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TimingBarPainter(position: _timingPos),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Escolhe o canto quando a barra passar no verde!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerVolley(0),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Canto Esq',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resolved ? null : () => _triggerVolley(1),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Centro Forte',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerVolley(2),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Canto Dir',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  ),
                ),
              ],
            ),
          ] else if (widget.type == MiniGameType.defesaGr) ...[
            const Text(
              'Lê a seta do avançado adversário e mergulha para o lado certo!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerKeeperDive(0),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Mergulhar Esq',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resolved ? null : () => _triggerKeeperDive(1),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Ficar Centro',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerKeeperDive(2),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Mergulhar Dir',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ] else if (widget.type == MiniGameType.intercecao) ...[
            const Text(
              'Toca no corredor iluminado a amarelo para cortar o passe!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerIntercept(0),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Esq',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerIntercept(1),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Centro',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerIntercept(2),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Dir',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ] else if (widget.type == MiniGameType.duelo) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 22,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TimingBarPainter(position: _timingPos),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _resolved ? null : _triggerDuel,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.shield),
                label: const Text(
                  'TOCA AQUI OU NO CAMPO NA ZONA VERDE',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ] else ...[
            Text(
              widget.type == MiniGameType.livre
                  ? 'Escolhe a curva e toca/aponta diretamente para o canto da baliza!'
                  : (widget.type == MiniGameType.penalti
                      ? 'Toca ou desliza o dedo para o canto da baliza e solta!'
                      : (widget.type == MiniGameType.canto
                          ? 'Toca ou aponta diretamente para o colega amarelo na área!'
                          : (widget.type == MiniGameType.umContraUm
                              ? 'Aponta rápido para um canto da baliza e solta antes do GR sair!'
                              : (widget.type == MiniGameType.passe
                                  ? 'Toca ou desliza diretamente para cima do colega amarelo!'
                                  : 'Toca ou aponta com o dedo dentro da baliza e solta!')))),
              style: const TextStyle(
                color: AppColors.inkSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _CurvePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CurvePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.greenSoft : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.green : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.green : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  final MiniGameType type;
  final PitchType pitchType;
  final Offset ballPos;
  final double ballScale;
  final double keeperX;
  final double keeperY;
  final double defenderX;
  final double wallCenterX;
  final double wallY;
  final Offset targetPos;
  final Offset? aimPoint;
  final Offset? previewControl;
  final Offset? previewEnd;
  final bool isShootingType;
  final int gkShotLane;
  final int activePassLane;
  final int? chosenLane;
  final double windX;
  final int windKmh;
  final bool impactFlash;

  _PitchPainter({
    required this.type,
    required this.pitchType,
    required this.ballPos,
    required this.ballScale,
    required this.keeperX,
    required this.keeperY,
    required this.defenderX,
    required this.wallCenterX,
    required this.wallY,
    required this.targetPos,
    required this.aimPoint,
    required this.previewControl,
    required this.previewEnd,
    required this.isShootingType,
    this.gkShotLane = 1,
    this.activePassLane = 1,
    this.chosenLane,
    this.windX = 0.0,
    this.windKmh = 0,
    this.impactFlash = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isPelado = pitchType.isPelado;
    final isEncharcado = pitchType == PitchType.relvaEncharcada;
    final isSintGasto = pitchType == PitchType.sinteticoGasto;
    final c1 = isPelado
        ? (pitchType == PitchType.peladoLama
            ? const Color(0xFF5C4033)
            : const Color(0xFF9C7A4C))
        : (isEncharcado
            ? const Color(0xFF14532D)
            : (isSintGasto
                ? const Color(0xFF2D7A4F)
                : const Color(0xFF15803D)));
    final c2 = isPelado
        ? (pitchType == PitchType.peladoLama
            ? const Color(0xFF4A3328)
            : const Color(0xFF8C6B3F))
        : (isEncharcado
            ? const Color(0xFF0F3F24)
            : (isSintGasto
                ? const Color(0xFF256842)
                : const Color(0xFF166534)));

    const stripes = 6;
    final stripeH = size.height / stripes;
    for (int i = 0; i < stripes; i++) {
      final paint = Paint()..color = i.isEven ? c1 : c2;
      canvas.drawRect(Rect.fromLTWH(0, i * stripeH, size.width, stripeH), paint);
    }

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Grande área e marca de penálti
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.14, size.height * 0.10, size.width * 0.72,
          size.height * 0.56),
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.64),
      3,
      Paint()..color = Colors.white70,
    );

    // Baliza (ligeiramente mais clara e convidativa ao toque)
    final goalRect = Rect.fromLTWH(
      size.width * 0.26,
      size.height * 0.03,
      size.width * 0.48,
      size.height * 0.09,
    );
    canvas.drawRect(
      goalRect,
      Paint()..color = Colors.white.withValues(alpha: 0.20),
    );
    canvas.drawRect(
      goalRect,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );

    // Zonas de canto sugeridas para facilitar toque em remates antes de apontar
    if (isShootingType && aimPoint == null) {
      final hintPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(
          Offset(size.width * 0.33, size.height * 0.08), 11, hintPaint);
      canvas.drawCircle(
          Offset(size.width * 0.67, size.height * 0.08), 11, hintPaint);
    }

    // Barreira nos livres diretos (4 jogadores)
    if (type == MiniGameType.livre) {
      for (int i = -1; i <= 2; i++) {
        final wx = (wallCenterX + (i - 0.5) * 0.056) * size.width;
        final wy = wallY * size.height;
        canvas.drawCircle(
          Offset(wx, wy),
          9.5,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawCircle(
          Offset(wx, wy),
          9.5,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }

    // Guarda-redes ou jogadores
    if (type == MiniGameType.cabeceamento) {
      // Arco do cruzamento de canto + anel de cabeceamento na pequena área
      final crossPath = Path()
        ..moveTo(size.width * 0.90, size.height * 0.66)
        ..quadraticBezierTo(
          size.width * 0.72,
          size.height * 0.16,
          size.width * 0.50,
          size.height * 0.28,
        );
      canvas.drawPath(
        crossPath,
        Paint()
          ..color = const Color(0xFFFACC15).withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      final targetPx = Offset(size.width * 0.50, size.height * 0.28);
      canvas.drawCircle(
        targetPx,
        24,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        targetPx,
        18,
        Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawCircle(
        Offset(size.width * 0.50, size.height * 0.29),
        13,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.drawCircle(
        Offset(size.width * 0.56, size.height * 0.24),
        12,
        Paint()..color = const Color(0xFFEF4444),
      );
      canvas.drawCircle(
        Offset(size.width * keeperX, size.height * 0.13),
        12,
        Paint()..color = const Color(0xFFF59E0B),
      );
    } else if (type == MiniGameType.volei) {
      // Arco da bola alta a cair à entrada da área
      final bouncePath = Path()
        ..moveTo(size.width * 0.14, size.height * 0.44)
        ..quadraticBezierTo(
          size.width * 0.34,
          size.height * 0.28,
          size.width * 0.50,
          size.height * 0.56,
        );
      canvas.drawPath(
        bouncePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        Offset(size.width * keeperX, size.height * 0.14),
        13,
        Paint()..color = const Color(0xFFF59E0B),
      );
      final laneXs = [0.33, 0.50, 0.67];
      for (int i = 0; i < 3; i++) {
        final selected = chosenLane == i;
        canvas.drawCircle(
          Offset(size.width * laneXs[i], size.height * 0.08),
          selected ? 14 : 10,
          Paint()
            ..color = selected
                ? const Color(0xFFFACC15).withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.38)
            ..style = selected ? PaintingStyle.fill : PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    } else if (type == MiniGameType.defesaGr) {
      // Perspetiva de defesa: avançado remata com seta/telegrafo para um dos 3 corredores
      final laneXs = [0.33, 0.50, 0.67];
      final targetX = laneXs[gkShotLane];
      final strikerPx = Offset(size.width * 0.50, size.height * 0.68);
      final targetPx = Offset(size.width * targetX, size.height * 0.12);
      canvas.drawLine(
        strikerPx,
        Offset(
          strikerPx.dx + (targetPx.dx - strikerPx.dx) * 0.62,
          strikerPx.dy + (targetPx.dy - strikerPx.dy) * 0.62,
        ),
        Paint()
          ..color = const Color(0xFFFACC15).withValues(alpha: 0.85)
          ..strokeWidth = 3.2,
      );
      canvas.drawCircle(
        Offset(
          strikerPx.dx + (targetPx.dx - strikerPx.dx) * 0.62,
          strikerPx.dy + (targetPx.dy - strikerPx.dy) * 0.62,
        ),
        6,
        Paint()..color = const Color(0xFFFACC15),
      );
      canvas.drawCircle(strikerPx, 14, Paint()..color = const Color(0xFFEF4444));
      final keeperDrawX = chosenLane != null ? laneXs[chosenLane!] : 0.50;
      canvas.drawCircle(
        Offset(size.width * keeperDrawX, size.height * 0.14),
        14,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.drawCircle(
        Offset(size.width * keeperDrawX, size.height * 0.14),
        14,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else if (type == MiniGameType.intercecao) {
      // 3 corredores verticais de passe
      final laneXs = [0.22, 0.50, 0.78];
      for (int i = 0; i < 3; i++) {
        final isActive = i == activePassLane;
        final rect = Rect.fromCenter(
          center: Offset(size.width * laneXs[i], size.height * 0.45),
          width: size.width * 0.24,
          height: size.height * 0.58,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          Paint()
            ..color = isActive
                ? const Color(0xFFFACC15).withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.08),
        );
        if (isActive) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = const Color(0xFFFACC15)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4,
          );
          canvas.drawCircle(
            Offset(size.width * laneXs[i], size.height * 0.24),
            12,
            Paint()..color = const Color(0xFFEF4444),
          );
        }
      }
      final userX = chosenLane != null ? laneXs[chosenLane!] : laneXs[1];
      canvas.drawCircle(
        Offset(size.width * userX, size.height * 0.68),
        14,
        Paint()..color = const Color(0xFF38BDF8),
      );
    } else if (isShootingType) {
      final gkCenter = Offset(size.width * keeperX, size.height * keeperY);
      canvas.drawCircle(gkCenter, 13, Paint()..color = const Color(0xFFF59E0B));
      canvas.drawCircle(
        gkCenter,
        13,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else if (type == MiniGameType.passe || type == MiniGameType.canto) {
      final targetPx = Offset(size.width * targetPos.dx, size.height * targetPos.dy);
      canvas.drawCircle(
        targetPx,
        26,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.30),
      );
      canvas.drawCircle(targetPx, 12, Paint()..color = const Color(0xFFFACC15));
      canvas.drawCircle(
        targetPx,
        12,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      final defPx = Offset(
        size.width * defenderX,
        size.height * (type == MiniGameType.canto ? 0.42 : 0.48),
      );
      canvas.drawCircle(defPx, 13, Paint()..color = const Color(0xFFEF4444));
    } else {
      final attPx = Offset(size.width * defenderX, size.height * 0.40);
      canvas.drawCircle(attPx, 15, Paint()..color = const Color(0xFFEF4444));
      final userPx = Offset(size.width * 0.5, size.height * 0.68);
      canvas.drawCircle(userPx, 15, Paint()..color = const Color(0xFF38BDF8));
    }

    // Trajetória curva e mira circular em tempo real onde o dedo aponta!
    if (aimPoint != null && previewControl != null && previewEnd != null) {
      final p0 = Offset(ballPos.dx * size.width, ballPos.dy * size.height);
      final p1 = Offset(
          previewControl!.dx * size.width, previewControl!.dy * size.height);
      final p2 =
          Offset(previewEnd!.dx * size.width, previewEnd!.dy * size.height);

      for (int i = 1; i <= 10; i++) {
        final t = i / 10;
        final u = 1 - t;
        final pt = Offset(
          u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
          u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
        );
        canvas.drawCircle(
          pt,
          3.2,
          Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.9),
        );
      }

      // Mira grande e nítida no destino (+ anel de dispersão no pelado)
      if (pitchType.bounceJitter > 0.015) {
        final scatterR = (pitchType.bounceJitter * size.width).clamp(16.0, 28.0);
        canvas.drawCircle(
          p2,
          scatterR,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.48)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      canvas.drawCircle(
        p2,
        16,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        p2,
        12,
        Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawCircle(p2, 3, Paint()..color = Colors.white);
    }

    // Indicador visual de vento no relvado (legível antes de rematar/passar)
    if (windKmh > 2 &&
        (isShootingType ||
            type == MiniGameType.passe ||
            type == MiniGameType.canto)) {
      final dir = windX >= 0 ? 1.0 : -1.0;
      final startX = size.width * (dir > 0 ? 0.78 : 0.94);
      final endX = startX + dir * (16.0 + (windKmh * 0.6).clamp(0.0, 18.0));
      final wy = size.height * 0.07;
      final windPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(startX, wy), Offset(endX, wy), windPaint);
      canvas.drawLine(
          Offset(endX, wy), Offset(endX - dir * 5, wy - 4), windPaint);
      canvas.drawLine(
          Offset(endX, wy), Offset(endX - dir * 5, wy + 4), windPaint);
    }

    // Poças subtis em relva encharcada
    if (pitchType.isEncharcado) {
      final puddlePaint = Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.14);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.30, size.height * 0.56),
          width: 44,
          height: 18,
        ),
        puddlePaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.70, size.height * 0.40),
          width: 38,
          height: 16,
        ),
        puddlePaint,
      );
    }

    // Bola (+ anel de impacto no hit-stop)
    final ballPx = Offset(size.width * ballPos.dx, size.height * ballPos.dy);
    final radius = 9.5 * ballScale;
    if (impactFlash) {
      canvas.drawCircle(
        ballPx,
        radius * 2.1,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );
    }
    canvas.drawCircle(
      ballPx + const Offset(2, 3),
      radius,
      Paint()..color = Colors.black38,
    );
    canvas.drawCircle(ballPx, radius, Paint()..color = Colors.white);
    canvas.drawCircle(
      ballPx,
      radius,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) =>
      oldDelegate.ballPos != ballPos ||
      oldDelegate.ballScale != ballScale ||
      oldDelegate.keeperX != keeperX ||
      oldDelegate.keeperY != keeperY ||
      oldDelegate.defenderX != defenderX ||
      oldDelegate.targetPos != targetPos ||
      oldDelegate.aimPoint != aimPoint ||
      oldDelegate.previewControl != previewControl ||
      oldDelegate.previewEnd != previewEnd ||
      oldDelegate.activePassLane != activePassLane ||
      oldDelegate.chosenLane != chosenLane ||
      oldDelegate.impactFlash != impactFlash;
}

class _TimingBarPainter extends CustomPainter {
  final double position;
  _TimingBarPainter({required this.position});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFDC2626),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.20, 0, size.width * 0.60, size.height),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.34, 0, size.width * 0.32, size.height),
      Paint()..color = const Color(0xFF16A34A),
    );

    final cursorX = position * size.width;
    canvas.drawRect(
      Rect.fromLTWH(cursorX - 4, 0, 8, size.height),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _TimingBarPainter oldDelegate) =>
      oldDelegate.position != position;
}
