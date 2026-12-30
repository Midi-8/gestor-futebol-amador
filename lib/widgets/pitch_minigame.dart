import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../theme/app_theme.dart';

class MiniGameOutcome {
  final bool success;
  final bool isGoal;
  final bool isAssist;
  final String headline;
  final String detail;
  final double ratingDelta;

  const MiniGameOutcome({
    required this.success,
    this.isGoal = false,
    this.isAssist = false,
    required this.headline,
    required this.detail,
    required this.ratingDelta,
  });
}

class PitchMiniGame extends StatefulWidget {
  final MiniGameType type;
  final PitchType pitchType;
  final int skillLevel; // 40..95
  final int minuto;
  final String contextText;
  final List<String> playerSkills;
  final ValueChanged<MiniGameOutcome> onComplete;

  const PitchMiniGame({
    super.key,
    required this.type,
    required this.pitchType,
    required this.skillLevel,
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

  String? _resultBanner;
  Color _resultColor = AppColors.green;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _targetX = 0.24 + rng.nextDouble() * 0.52;
    _windX = (widget.type == MiniGameType.penalti ||
            widget.type == MiniGameType.duelo ||
            widget.type == MiniGameType.drible)
        ? 0.0
        : (rng.nextDouble() * 2 - 1) * 0.55;
    _windKmh = (_windX.abs() * 22).round();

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

    // Movimento mais suave e legível para jogar no telemóvel (Sangue Frio abranda ainda mais o GR!)
    _loopController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: hasSangueFrio ? 2900 : 2250),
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
  }

  @override
  void dispose() {
    _loopController.dispose();
    _ballController.dispose();
    super.dispose();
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

  (Offset, Offset) _computeTrajectoryToTarget(Offset aimNorm, {bool withJitter = false}) {
    // Em remates, se o utilizador tocar na metade superior da área, direciona suavemente até à linha de baliza
    double endX = aimNorm.dx;
    double endY = aimNorm.dy;

    if (_isShootingType && endY <= 0.34) {
      endY = 0.09;
    }

    // Efeito de vento suave + ligeiro erro consoante o OVR (Pé Canhão reduz vento; Mestre da Trivela aumenta curva!)
    final hasPeCanhao = widget.playerSkills.contains('pe_canhao');
    final hasTrivela = widget.playerSkills.contains('mestre_curva');
    final windDrift = _windX * (hasPeCanhao ? 0.02 : 0.05);
    final skillError =
        withJitter ? ((85 - widget.skillLevel) / 2200).clamp(0.0, 0.022) : 0.0;
    final jitterX =
        withJitter ? (Random().nextDouble() * 2 - 1) * skillError : 0.0;

    // A curva faz a bola contornar pelo lado da curva e terminar perto do ponto apontado
    final finalEnd = Offset(
      (endX + windDrift + jitterX).clamp(0.06, 0.94),
      endY.clamp(0.07, 0.72),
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
    final (ctrl, end) = _computeTrajectoryToTarget(_aimPoint!, withJitter: true);
    final rng = Random();
    if (widget.type == MiniGameType.penalti) {
      final choices = [0.33, 0.50, 0.67];
      _penaltyKeeperTargetX = choices[rng.nextInt(choices.length)];
    }

    setState(() {
      _shotTaken = true;
      _p0 = _ballPos;
      _p1 = ctrl;
      _p2 = end;
      _aimPoint = null;
    });

    _ballController.forward(from: 0);
  }

  void _checkMidFlightCollision() {
    if (_resolved) return;

    // Barreira nos livres diretos
    if (widget.type == MiniGameType.livre) {
      if ((_ballPos.dy - _wallY).abs() < 0.032 &&
          (_ballPos.dx - _wallCenterX).abs() < 0.115) {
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

    // Guarda-redes (remate, livre, penálti, 1v1)
    if (_isShootingType) {
      final reach = widget.type == MiniGameType.penalti
          ? 0.085
          : (widget.type == MiniGameType.umContraUm ? 0.082 : 0.072);
      if ((_ballPos.dy - _keeperY).abs() < 0.048 &&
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
      if ((_ballPos.dy - 0.48).abs() < 0.042 &&
          (_ballPos.dx - _defenderX).abs() < 0.078) {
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
      if (dist <= 0.19) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'GOLO DE CABEÇA!',
          detail: 'Cruzamento milimétrico na área e cabeceamento letal!',
          ratingDelta: 1.3,
        ));
      } else if (dist <= 0.28) {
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
      if (dist <= 0.18) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'ASSISTÊNCIA — GOLO!',
          detail: 'Passe perfeito a isolar o colega na cara do golo!',
          ratingDelta: 1.2,
        ));
      } else if (dist <= 0.28) {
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
    if (distFromCenter <= 0.17) {
      _finish(const MiniGameOutcome(
        success: true,
        headline: 'CORTE LIMPO!',
        detail: 'Entrada exemplar na bola! Travaste o contra-ataque.',
        ratingDelta: 0.9,
      ));
    } else if (distFromCenter <= 0.31) {
      _finish(const MiniGameOutcome(
        success: true,
        headline: 'ALÍVIO PARA FORA!',
        detail: 'Afastaste o perigo mesmo em cima da hora.',
        ratingDelta: 0.3,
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

  void _finish(MiniGameOutcome outcome) {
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
                widget.pitchType.label,
                style: const TextStyle(
                  color: AppColors.inkMuted,
                  fontSize: 11.5,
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
                onPointerDown: (e) {
                  if (widget.type == MiniGameType.duelo) {
                    _triggerDuel();
                  } else {
                    _updateAim(e.localPosition, size);
                  }
                },
                onPointerMove: (e) => _updateAim(e.localPosition, size),
                onPointerUp: (_) => _releaseKick(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Absorve arrasto vertical para impedir o ecrã de fazer scroll no telemóvel
                  onVerticalDragStart: (_) {},
                  onVerticalDragUpdate: (_) {},
                  onVerticalDragEnd: (_) {},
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
                              pitchType: widget.pitchType,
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
                                BoxShadow(color: Colors.black38, blurRadius: 12),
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
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isPelado =
        pitchType == PitchType.pelado || pitchType == PitchType.peladoLama;
    final c1 = isPelado
        ? (pitchType == PitchType.peladoLama
            ? const Color(0xFF5C4033)
            : const Color(0xFF9C7A4C))
        : const Color(0xFF15803D);
    final c2 = isPelado
        ? (pitchType == PitchType.peladoLama
            ? const Color(0xFF4A3328)
            : const Color(0xFF8C6B3F))
        : const Color(0xFF166534);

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
    if (isShootingType) {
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

      // Mira grande e nítida no destino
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

    // Bola
    final ballPx = Offset(size.width * ballPos.dx, size.height * ballPos.dy);
    final radius = 9.5 * ballScale;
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
      oldDelegate.previewEnd != previewEnd;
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
