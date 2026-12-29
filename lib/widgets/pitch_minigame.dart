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
  final ValueChanged<MiniGameOutcome> onComplete;

  const PitchMiniGame({
    super.key,
    required this.type,
    required this.pitchType,
    required this.skillLevel,
    required this.minuto,
    required this.contextText,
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
  Offset? _dragStart;
  Offset? _dragCurrent;
  bool _shotTaken = false;
  bool _resolved = false;

  // Curva (-1.0 esq .. +1.0 dir) e Vento (-1.0 .. +1.0)
  double _swerve = 0.0;
  late final double _windX;
  late final int _windKmh;

  // Quadratic Bézier trajectory
  Offset _p0 = const Offset(0.5, 0.80);
  Offset _p1 = const Offset(0.5, 0.45);
  Offset _p2 = const Offset(0.5, 0.12);

  // Target for pass
  late final double _targetX;
  final double _targetY = 0.24;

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
  Color _resultColor = Colors.greenAccent;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _targetX = 0.22 + rng.nextDouble() * 0.56;
    _windX = widget.type == MiniGameType.penalti
        ? 0.0
        : (rng.nextDouble() * 2 - 1) * 0.85;
    _windKmh = (_windX.abs() * 28).round();

    if (widget.type == MiniGameType.penalti) {
      _ballPos = const Offset(0.5, 0.64);
      _wallCenterX = 0.5;
    } else if (widget.type == MiniGameType.livre) {
      final bx = 0.32 + rng.nextDouble() * 0.36;
      _ballPos = Offset(bx, 0.82);
      // Barreira posicionada entre a bola e o poste mais próximo
      _wallCenterX = (bx + 0.5) / 2 + (bx < 0.5 ? -0.04 : 0.04);
    } else if (widget.type == MiniGameType.canto) {
      _ballPos = Offset(rng.nextBool() ? 0.10 : 0.90, 0.80);
      _wallCenterX = 0.5;
    } else if (widget.type == MiniGameType.umContraUm) {
      _ballPos = const Offset(0.5, 0.82);
      _wallCenterX = 0.5;
    } else {
      _ballPos = Offset(0.32 + rng.nextDouble() * 0.36, 0.80);
      _wallCenterX = 0.5;
    }
    _p0 = _ballPos;

    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    )..addListener(() {
        setState(() {
          _moverPhase = _loopController.value;
          _timingPos = (sin(_loopController.value * 2 * pi) + 1) / 2;
        });
      });
    _loopController.repeat();

    _ballController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addListener(() {
        final t = Curves.easeOutCubic.transform(_ballController.value);
        final u = 1 - t;
        final pos = Offset(
          u * u * _p0.dx + 2 * u * t * _p1.dx + t * t * _p2.dx,
          u * u * _p0.dy + 2 * u * t * _p1.dy + t * t * _p2.dy,
        );
        setState(() {
          _ballPos = pos;
          _ballScale = 1.0 + sin(t * pi) * 0.42;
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
      return _shotTaken ? _penaltyKeeperX : (0.5 + sin(_moverPhase * 2 * pi) * 0.04);
    }
    if (widget.type == MiniGameType.umContraUm) {
      return 0.5 + sin(_moverPhase * 2 * pi) * 0.10;
    }
    return 0.5 + sin(_moverPhase * 2 * pi) * 0.18;
  }

  double get _keeperY {
    if (widget.type == MiniGameType.umContraUm) {
      return 0.16 + ((sin(_moverPhase * 2 * pi - pi / 2) + 1) / 2) * 0.28;
    }
    return 0.14;
  }

  double get _cornerTargetX => 0.5 + sin(_moverPhase * 2 * pi) * 0.22;

  double get _defenderX => 0.5 + cos(_moverPhase * 2 * pi) * 0.26;

  void _onPanStart(DragStartDetails details) {
    if (_shotTaken ||
        widget.type == MiniGameType.duelo ||
        widget.type == MiniGameType.drible) {
      return;
    }
    setState(() {
      _dragStart = details.localPosition;
      _dragCurrent = details.localPosition;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_shotTaken ||
        widget.type == MiniGameType.duelo ||
        widget.type == MiniGameType.drible) {
      return;
    }
    setState(() {
      _dragCurrent = details.localPosition;
    });
  }

  (Offset, Offset) _computeControlAndEnd(Offset delta) {
    var dir = delta;
    if (dir.dy > 20) dir = -dir;

    final normalizedPower = (dir.distance / 170).clamp(0.38, 1.15);
    final pitchSpeed = widget.type == MiniGameType.penalti
        ? 1.05
        : widget.pitchType.speedMultiplier;
    final skillError = ((85 - widget.skillLevel) / 1100).clamp(0.0, 0.04);
    final jitterX = (Random().nextDouble() * 2 - 1) * skillError;

    final unitDx = dir.dx / dir.distance;
    final unitDy = (dir.dy / dir.distance).clamp(-1.0, -0.25);

    final travelDist =
        (widget.type == MiniGameType.penalti ? 0.62 : 0.80) * normalizedPower * pitchSpeed;

    final curveEffect = (_swerve * 0.22) + (_windX * 0.09);
    final rawEndX = _ballPos.dx + unitDx * travelDist + curveEffect + jitterX;
    final rawEndY = _ballPos.dy + unitDy * travelDist;

    final end = Offset(rawEndX.clamp(0.05, 0.95), rawEndY.clamp(0.06, 0.76));
    final midX = ((_ballPos.dx + end.dx) / 2 - curveEffect * 0.85).clamp(0.05, 0.95);
    final midY = (_ballPos.dy + end.dy) / 2;
    return (Offset(midX, midY), end);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_shotTaken || _dragStart == null || _dragCurrent == null) return;
    final delta = _dragCurrent! - _dragStart!;
    if (delta.distance < 18) {
      setState(() {
        _dragStart = null;
        _dragCurrent = null;
      });
      return;
    }

    final (ctrl, end) = _computeControlAndEnd(delta);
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
      _dragStart = null;
      _dragCurrent = null;
    });

    _ballController.forward(from: 0);
  }

  void _checkMidFlightCollision() {
    if (_resolved) return;

    // Barreira nos livres diretos
    if (widget.type == MiniGameType.livre) {
      if ((_ballPos.dy - _wallY).abs() < 0.035 &&
          (_ballPos.dx - _wallCenterX).abs() < 0.13) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'NA BARREIRA!',
          detail: 'A bola bateu na barreira! Usa mais curva para contornar.',
          ratingDelta: -0.2,
        ));
        return;
      }
    }

    // Guarda-redes (remate, livre, penálti, 1v1)
    if (widget.type == MiniGameType.remate ||
        widget.type == MiniGameType.livre ||
        widget.type == MiniGameType.penalti ||
        widget.type == MiniGameType.umContraUm) {
      final reach = widget.type == MiniGameType.penalti
          ? 0.095
          : (widget.type == MiniGameType.umContraUm ? 0.09 : 0.08);
      if ((_ballPos.dy - _keeperY).abs() < 0.05 &&
          (_ballPos.dx - _keeperX).abs() < reach) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'DEFESA DO GUARDA-REDES!',
          detail: 'O guardião saiu bem dos postes e travou o remate.',
          ratingDelta: -0.2,
        ));
      }
    } else if (widget.type == MiniGameType.passe) {
      if ((_ballPos.dy - 0.48).abs() < 0.045 &&
          (_ballPos.dx - _defenderX).abs() < 0.09) {
        _resolved = true;
        _ballController.stop();
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'PASSE INTERCETADO!',
          detail: 'O defesa leu a trajetória e cortou a bola.',
          ratingDelta: -0.3,
        ));
      }
    }
  }

  void _finalizeBallOutcome() {
    if (_resolved) return;
    _resolved = true;

    if (widget.type == MiniGameType.remate ||
        widget.type == MiniGameType.livre ||
        widget.type == MiniGameType.penalti ||
        widget.type == MiniGameType.umContraUm) {
      final reachedGoalLine = _ballPos.dy <= 0.15;
      final hitPost = reachedGoalLine &&
          ((_ballPos.dx >= 0.25 && _ballPos.dx < 0.29) ||
              (_ballPos.dx > 0.71 && _ballPos.dx <= 0.75));
      final inGoalX = _ballPos.dx >= 0.29 && _ballPos.dx <= 0.71;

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
              ? 'Curva perfeita por fora da barreira!'
              : (is1v1
                  ? 'Finalização fria por baixo do guarda-redes!'
                  : 'Finalização certeira sem hipótese para o guarda-redes!'),
          ratingDelta: isFreeKick ? 1.6 : (is1v1 ? 1.5 : 1.4),
        ));
      } else if (!reachedGoalLine) {
        _finish(MiniGameOutcome(
          success: false,
          headline: 'SEM FORÇA!',
          detail: widget.pitchType == PitchType.peladoLama
              ? 'A lama travou a bola antes da baliza!'
              : 'Faltou potência ao remate.',
          ratingDelta: -0.3,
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
      if (dist <= 0.16) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'GOLO DE CABEÇA!',
          detail: 'Cruzamento tenso ao primeiro poste e cabeceamento letal!',
          ratingDelta: 1.3,
        ));
      } else if (dist <= 0.25) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          headline: 'CRUZAMENTO PERIGOSO!',
          detail: 'A bola gerou confusão na pequena área.',
          ratingDelta: 0.5,
        ));
      } else {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'ALÍVIO DA DEFESA!',
          detail: 'O central antecipou-se e afastou o canto.',
          ratingDelta: -0.2,
        ));
      }
    } else if (widget.type == MiniGameType.passe) {
      final dist = (_ballPos - Offset(_targetX, _targetY)).distance;
      if (dist <= 0.15) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          isGoal: true,
          headline: 'ASSISTÊNCIA — GOLO!',
          detail: 'Passe milimétrico a isolar o colega na cara do golo!',
          ratingDelta: 1.2,
        ));
      } else if (dist <= 0.24) {
        _finish(const MiniGameOutcome(
          success: true,
          isAssist: true,
          headline: 'BOM PASSE!',
          detail: 'A equipa manteve a posse e criou perigo.',
          ratingDelta: 0.5,
        ));
      } else {
        _finish(const MiniGameOutcome(
          success: false,
          headline: 'PASSE LONGO DEMAIS!',
          detail: 'A bola perdeu-se pela linha de fundo.',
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
        headline: 'CORTE LIMPO!',
        detail: 'Entrada exemplar na bola! Travaste o contra-ataque.',
        ratingDelta: 0.9,
      ));
    } else if (distFromCenter <= 0.27) {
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

    if (side == 'esq' && defX > 0.48) {
      beatDefender = true;
      spectacular = defX > 0.58;
    } else if (side == 'dir' && defX < 0.52) {
      beatDefender = true;
      spectacular = defX < 0.42;
    } else if (side == 'tunel') {
      final chance = (0.35 + (widget.skillLevel - 55) * 0.01).clamp(0.25, 0.72);
      beatDefender = Random().nextDouble() < chance;
      spectacular = beatDefender;
    }

    if (beatDefender && spectacular) {
      _finish(const MiniGameOutcome(
        success: true,
        isGoal: true,
        headline: 'FINTA DE CRAQUE — GOLO!',
        detail: 'Deixaste o defesa sentado no relvado e finalizaste com classe!',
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
        detail: 'O defesa adivinhou o lado da finta e roubou a bola.',
        ratingDelta: -0.4,
      ));
    }
  }

  void _finish(MiniGameOutcome outcome) {
    setState(() {
      _resultBanner = outcome.headline;
      _resultColor =
          outcome.success ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    });
    Future.delayed(const Duration(milliseconds: 950), () {
      if (mounted) widget.onComplete(outcome);
    });
  }

  @override
  Widget build(BuildContext context) {
    final showSwerve = widget.type == MiniGameType.remate ||
        widget.type == MiniGameType.livre ||
        widget.type == MiniGameType.passe ||
        widget.type == MiniGameType.canto ||
        widget.type == MiniGameType.umContraUm;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.green,
          width: 1.5,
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
              if (_windKmh > 2 &&
                  widget.type != MiniGameType.duelo &&
                  widget.type != MiniGameType.drible) ...[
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
          Text(
            widget.contextText,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 250.0;
              final size = Size(width, height);
              return GestureDetector(
                onPanStart: _onPanStart,
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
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
                          dragStart: _dragStart,
                          dragCurrent: _dragCurrent,
                          swerve: _swerve,
                          windX: _windX,
                        ),
                      ),
                      if (_resultBanner != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _resultColor.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Colors.black54, blurRadius: 12),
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
              );
            },
          ),
          const SizedBox(height: 10),
          if (showSwerve && !_shotTaken) ...[
            Row(
              children: [
                const Text('Curva Esq.',
                    style: TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                Expanded(
                  child: Slider(
                    value: _swerve,
                    min: -1.0,
                    max: 1.0,
                    divisions: 10,
                    activeColor: AppColors.green,
                    onChanged: (v) => setState(() => _swerve = v),
                  ),
                ),
                const Text('Curva Dir.',
                    style: TextStyle(fontSize: 11, color: AppColors.inkMuted)),
              ],
            ),
          ],
          if (widget.type == MiniGameType.drible) ...[
            const Text(
              'Escolhe o lado aberto consoante o movimento do defesa!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerDribble('esq'),
                    child: const Text('Esquerda'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _resolved ? null : () => _triggerDribble('tunel'),
                    child: const Text('Túnel'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    onPressed: _resolved ? null : () => _triggerDribble('dir'),
                    child: const Text('Direita'),
                  ),
                ),
              ],
            ),
          ] else if (widget.type == MiniGameType.duelo) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 18,
                width: double.infinity,
                child: CustomPaint(
                  painter: _TimingBarPainter(position: _timingPos),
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
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.shield),
                label: const Text(
                  'DESARMAR NA ZONA VERDE',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ] else ...[
            Text(
              widget.type == MiniGameType.livre
                  ? 'Ajusta a curva e arrasta para contornar a barreira!'
                  : (widget.type == MiniGameType.penalti
                      ? 'Arrasta para escolher o canto e a força do penálti!'
                      : (widget.type == MiniGameType.canto
                          ? 'Ajusta a curva e cruza para a cabeça do colega (amarelo)!'
                          : (widget.type == MiniGameType.umContraUm
                              ? 'O guarda-redes está a sair! Arrasta rápido para o canto!'
                              : (widget.type == MiniGameType.passe
                                  ? 'Arrasta para passar ao colega (círculo amarelo)!'
                                  : 'Ajusta a curva e arrasta na direção da baliza!')))),
              style: const TextStyle(
                color: AppColors.inkSecondary,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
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
  final Offset? dragStart;
  final Offset? dragCurrent;
  final double swerve;
  final double windX;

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
    required this.dragStart,
    required this.dragCurrent,
    required this.swerve,
    required this.windX,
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
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Grande área e marca de penálti
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.16, size.height * 0.10, size.width * 0.68,
          size.height * 0.56),
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.64),
      3,
      Paint()..color = Colors.white70,
    );

    // Baliza
    final goalRect = Rect.fromLTWH(
      size.width * 0.28,
      size.height * 0.04,
      size.width * 0.44,
      size.height * 0.08,
    );
    canvas.drawRect(
      goalRect,
      Paint()..color = Colors.white.withValues(alpha: 0.15),
    );
    canvas.drawRect(
      goalRect,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );

    // Barreira nos livres diretos (4 jogadores)
    if (type == MiniGameType.livre) {
      for (int i = -1; i <= 2; i++) {
        final wx = (wallCenterX + (i - 0.5) * 0.062) * size.width;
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
    if (type == MiniGameType.remate ||
        type == MiniGameType.livre ||
        type == MiniGameType.penalti ||
        type == MiniGameType.umContraUm) {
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
        22,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.28),
      );
      canvas.drawCircle(targetPx, 11, Paint()..color = const Color(0xFFFACC15));

      final defPx = Offset(
        size.width * defenderX,
        size.height * (type == MiniGameType.canto ? 0.42 : 0.48),
      );
      canvas.drawCircle(defPx, 13, Paint()..color = const Color(0xFFEF4444));
    } else {
      final attPx = Offset(size.width * defenderX, size.height * 0.40);
      canvas.drawCircle(attPx, 14, Paint()..color = const Color(0xFFEF4444));
      final userPx = Offset(size.width * 0.5, size.height * 0.68);
      canvas.drawCircle(userPx, 14, Paint()..color = const Color(0xFF38BDF8));
    }

    // Pré-visualização da trajetória curva durante o drag
    if (dragStart != null &&
        dragCurrent != null &&
        type != MiniGameType.duelo &&
        type != MiniGameType.drible) {
      var delta = dragCurrent! - dragStart!;
      if (delta.dy > 20) delta = -delta;
      if (delta.distance > 14) {
        final power = (delta.distance / 170).clamp(0.0, 1.0);
        final arrowColor = Color.lerp(
          const Color(0xFF4ADE80),
          const Color(0xFFEF4444),
          power,
        )!;
        final ballPx = Offset(size.width * ballPos.dx, size.height * ballPos.dy);
        final clamped = delta / delta.distance * min(delta.distance, 150.0);
        final rawEnd = ballPx + clamped;
        final curvePx = (swerve * 0.22 + windX * 0.09) * size.width;
        final endPx = Offset(
          (rawEnd.dx + curvePx).clamp(12.0, size.width - 12.0),
          rawEnd.dy.clamp(12.0, size.height - 12.0),
        );
        final ctrlPx = Offset(
          (ballPx.dx + endPx.dx) / 2 - curvePx * 0.85,
          (ballPx.dy + endPx.dy) / 2,
        );

        final path = Path()
          ..moveTo(ballPx.dx, ballPx.dy)
          ..quadraticBezierTo(ctrlPx.dx, ctrlPx.dy, endPx.dx, endPx.dy);
        canvas.drawPath(
          path,
          Paint()
            ..color = arrowColor
            ..strokeWidth = 3.5
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(endPx, 5, Paint()..color = arrowColor);
      }
    }

    // Bola com sombra de altura
    final ballPx = Offset(size.width * ballPos.dx, size.height * ballPos.dy);
    final radius = 9.0 * ballScale;
    canvas.drawCircle(
      ballPx + Offset(3 * ballScale, 5 * ballScale),
      8.5,
      Paint()..color = Colors.black38,
    );
    canvas.drawCircle(ballPx, radius, Paint()..color = Colors.white);
    canvas.drawCircle(
      ballPx,
      radius,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) => true;
}

class _TimingBarPainter extends CustomPainter {
  final double position;
  _TimingBarPainter({required this.position});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.23, 0, size.width * 0.54, size.height),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.37, 0, size.width * 0.26, size.height),
      Paint()..color = const Color(0xFF22C55E),
    );

    final markerX = position * size.width;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(markerX, size.height / 2),
        width: 6,
        height: size.height,
      ),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _TimingBarPainter oldDelegate) => true;
}
