import 'dart:math';
import 'package:flutter/material.dart';
import '../services/feedback_service.dart';
import '../theme/app_theme.dart';

class PenaltyShootoutWidget extends StatefulWidget {
  final String userTeamName;
  final String oppTeamName;
  final bool hasSangueFrio;
  final void Function(bool userWon, int userPens, int oppPens) onComplete;

  const PenaltyShootoutWidget({
    super.key,
    required this.userTeamName,
    required this.oppTeamName,
    this.hasSangueFrio = false,
    required this.onComplete,
  });

  @override
  State<PenaltyShootoutWidget> createState() => _PenaltyShootoutWidgetState();
}

class _PenaltyShootoutWidgetState extends State<PenaltyShootoutWidget> {
  final Random _rng = Random();

  final List<bool> _userResults = [];
  final List<bool> _oppResults = [];
  bool _isUserTurn = true;
  bool _animating = false;
  bool _finished = false;

  int? _lastBallLane; // 0 = esq, 1 = centro, 2 = dir
  int? _lastKeeperLane;
  String _statusText = 'Tua vez de bater! Escolhe o canto da baliza.';

  int get _userScore => _userResults.where((r) => r).length;
  int get _oppScore => _oppResults.where((r) => r).length;

  void _checkFinished() {
    final uTaken = _userResults.length;
    final oTaken = _oppResults.length;

    if (uTaken <= 5 && oTaken <= 5) {
      final uRem = 5 - uTaken;
      final oRem = 5 - oTaken;
      if (_userScore > _oppScore + oRem) {
        _finish(true);
        return;
      }
      if (_oppScore > _userScore + uRem) {
        _finish(false);
        return;
      }
    } else if (uTaken == oTaken && _userScore != _oppScore) {
      _finish(_userScore > _oppScore);
    }
  }

  void _finish(bool won) {
    setState(() {
      _finished = true;
      _statusText = won
          ? 'VITÓRIA NOS PENÁLTIS ($_userScore-$_oppScore)!'
          : 'ELIMINADO NOS PENÁLTIS ($_userScore-$_oppScore).';
    });
    FeedbackService.whistle();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) widget.onComplete(won, _userScore, _oppScore);
    });
  }

  void _chooseLane(int lane) {
    if (_animating || _finished) return;
    FeedbackService.kick();

    if (_isUserTurn) {
      // Utilizador bate o penálti
      int keeperLane = _rng.nextInt(3);
      // Sangue Frio reduz ligeiramente a chance de o GR adivinhar
      if (widget.hasSangueFrio && keeperLane == lane && _rng.nextDouble() < 0.35) {
        keeperLane = (lane + 1) % 3;
      }
      final scored = keeperLane != lane;
      setState(() {
        _animating = true;
        _lastBallLane = lane;
        _lastKeeperLane = keeperLane;
        _userResults.add(scored);
        _statusText = scored
            ? 'GOLO! Bola no fundo das redes!'
            : 'DEFESA! O guarda-redes adivinhou o lado!';
      });
      if (scored) {
        FeedbackService.goal();
      } else {
        FeedbackService.miss();
      }
    } else {
      // Utilizador defende como Guarda-Redes!
      final oppShotLane = _rng.nextInt(3);
      final saved = oppShotLane == lane;
      setState(() {
        _animating = true;
        _lastBallLane = oppShotLane;
        _lastKeeperLane = lane;
        _oppResults.add(!saved);
        _statusText = saved
            ? 'GRANDE DEFESA! Voaste para o canto certo!'
            : 'Golo do ${widget.oppTeamName} — atirou para o outro lado.';
      });
      if (saved) {
        FeedbackService.goal();
      } else {
        FeedbackService.miss();
      }
    }

    Future.delayed(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      _checkFinished();
      if (_finished) return;
      setState(() {
        _animating = false;
        _isUserTurn = !_isUserTurn;
        _lastBallLane = null;
        _lastKeeperLane = null;
        final suddenDeath = _userResults.length >= 5 && _oppResults.length >= 5;
        final prefix = suddenDeath ? 'MORTE SÚBITA! ' : '';
        _statusText = _isUserTurn
            ? '${prefix}Tua vez de bater! Escolhe o canto.'
            : '${prefix}Tua vez de DEFENDER! Para onde te atiras?';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.amber, width: 1.8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sports_soccer, color: AppColors.amber, size: 18),
              const SizedBox(width: 6),
              Text(
                'DESEMPATE POR PENÁLTIS • $_userScore - $_oppScore',
                style: const TextStyle(
                  color: AppColors.amber,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Placar visual de bolinhas
          _DotsRow(label: widget.userTeamName, results: _userResults),
          const SizedBox(height: 6),
          _DotsRow(label: widget.oppTeamName, results: _oppResults),
          const SizedBox(height: 12),

          // Visual da baliza
          Container(
            height: 135,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF15803D),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Poste e barra
                Positioned(
                  top: 14,
                  left: 22,
                  right: 22,
                  bottom: 24,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      border: const Border(
                        top: BorderSide(color: Colors.white, width: 4),
                        left: BorderSide(color: Colors.white, width: 4),
                        right: BorderSide(color: Colors.white, width: 4),
                      ),
                    ),
                  ),
                ),
                // Guarda-redes
                AnimatedAlign(
                  duration: const Duration(milliseconds: 280),
                  alignment: Alignment(
                    _lastKeeperLane == null
                        ? 0.0
                        : (_lastKeeperLane == 0
                            ? -0.62
                            : (_lastKeeperLane == 2 ? 0.62 : 0.0)),
                    0.15,
                  ),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isUserTurn
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF38BDF8),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'GR',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                // Bola
                AnimatedAlign(
                  duration: const Duration(milliseconds: 260),
                  alignment: Alignment(
                    _lastBallLane == null
                        ? 0.0
                        : (_lastBallLane == 0
                            ? -0.62
                            : (_lastBallLane == 2 ? 0.62 : 0.0)),
                    _lastBallLane == null ? 0.78 : -0.35,
                  ),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 1.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: (_animating || _finished)
                      ? null
                      : () => _chooseLane(0),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _isUserTurn ? AppColors.green : AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    _isUserTurn ? 'Esquerda' : 'Saltar Esq',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton(
                  onPressed: (_animating || _finished)
                      ? null
                      : () => _chooseLane(1),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    _isUserTurn ? 'Centro' : 'Ficar Meio',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton(
                  onPressed: (_animating || _finished)
                      ? null
                      : () => _chooseLane(2),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _isUserTurn ? AppColors.green : AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    _isUserTurn ? 'Direita' : 'Saltar Dir',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DotsRow extends StatelessWidget {
  final String label;
  final List<bool> results;

  const _DotsRow({required this.label, required this.results});

  @override
  Widget build(BuildContext context) {
    final totalDots = results.length > 5 ? results.length : 5;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(totalDots, (i) {
            Color c = AppColors.surfaceMuted;
            if (i < results.length) {
              c = results[i] ? AppColors.green : AppColors.red;
            }
            return Container(
              margin: const EdgeInsets.only(left: 4),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c,
                border: Border.all(color: AppColors.border),
              ),
            );
          }),
        ),
      ],
    );
  }
}
