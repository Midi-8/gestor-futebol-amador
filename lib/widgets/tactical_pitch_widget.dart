import 'package:flutter/material.dart';
import '../models/game_mode.dart';
import '../models/player.dart';

class TacticalPitchWidget extends StatefulWidget {
  final Formation formation;
  final List<Player> starters;
  final Map<String, List<double>> customPositions;
  final String? selectedPlayerId;
  final ValueChanged<Player>? onPlayerTap;
  final void Function(String playerId, double x, double y)? onPlayerMoved;
  final ValueChanged<bool>? onDraggingChanged;

  const TacticalPitchWidget({
    super.key,
    required this.formation,
    required this.starters,
    this.customPositions = const {},
    this.selectedPlayerId,
    this.onPlayerTap,
    this.onPlayerMoved,
    this.onDraggingChanged,
  });

  @override
  State<TacticalPitchWidget> createState() => _TacticalPitchWidgetState();
}

class _TacticalPitchWidgetState extends State<TacticalPitchWidget> {
  String? _draggingId;
  Offset? _draggingNorm;

  Map<String, Offset> _resolvePositions(List<Player> ordered) {
    final slots = widget.formation.defaultSlots;
    final map = <String, Offset>{};
    for (int i = 0; i < ordered.length; i++) {
      final p = ordered[i];
      if (_draggingId == p.id && _draggingNorm != null) {
        map[p.id] = _draggingNorm!;
        continue;
      }
      final custom = widget.customPositions[p.id];
      if (custom != null && custom.length >= 2) {
        map[p.id] = Offset(custom[0], custom[1]);
      } else {
        final slot = slots[i.clamp(0, slots.length - 1)];
        map[p.id] = Offset(slot.$1, slot.$2);
      }
    }
    return map;
  }

  String _computeDynamicShape(Map<String, Offset> positions, List<Player> ordered) {
    if (ordered.length < 11) return '${ordered.length} em campo';
    int def = 0, med = 0, ava = 0;
    for (int i = 0; i < ordered.length; i++) {
      final p = ordered[i];
      final y = positions[p.id]?.dy ?? 0.5;
      if (y >= 0.83) continue; // Guarda-redes
      if (y >= 0.62) {
        def++;
      } else if (y >= 0.34) {
        med++;
      } else {
        ava++;
      }
    }
    return '$def-$med-$ava';
  }

  @override
  Widget build(BuildContext context) {
    final ordered = List<Player>.from(widget.starters)
      ..sort((a, b) => a.posicao.index.compareTo(b.posicao.index));
    final positions = _resolvePositions(ordered);
    final shapeLabel = _computeDynamicShape(positions, ordered);
    final hasCustom = widget.customPositions.isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 340,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF14532D), Color(0xFF166534), Color(0xFF15803D)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: Colors.black12),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 340.0;

            return Stack(
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size(width, height),
                    painter: _TacticalLinesPainter(),
                  ),
                ),
                // Etiqueta de estrutura tática ao vivo
                Positioned(
                  top: 8,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      hasCustom
                          ? 'Livre: $shapeLabel'
                          : 'Formação: ${widget.formation.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  top: 8,
                  right: 10,
                  child: Text(
                    'ATAQUE',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                ...ordered.map((p) {
                  final norm = positions[p.id] ?? const Offset(0.5, 0.5);
                  final left = (norm.dx * width - 34).clamp(2.0, width - 70.0);
                  final top = (norm.dy * height - 26).clamp(16.0, height - 58.0);
                  final isSelected = widget.selectedPlayerId == p.id;
                  final isDragging = _draggingId == p.id;

                  final energyColor = p.energia >= 70
                      ? const Color(0xFF4ADE80)
                      : (p.energia >= 40
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFEF4444));
                  final shortName = p.nome.split(' ').last;

                  return Positioned(
                    left: left,
                    top: top,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onPlayerTap != null
                          ? () => widget.onPlayerTap!(p)
                          : null,
                      onPanStart: widget.onPlayerMoved == null
                          ? null
                          : (_) {
                              widget.onDraggingChanged?.call(true);
                              setState(() {
                                _draggingId = p.id;
                                _draggingNorm = norm;
                              });
                            },
                      onPanUpdate: widget.onPlayerMoved == null
                          ? null
                          : (details) {
                              if (_draggingId != p.id || _draggingNorm == null) {
                                return;
                              }
                              final nx = (_draggingNorm!.dx +
                                      details.delta.dx / width)
                                  .clamp(0.08, 0.92);
                              final ny = (_draggingNorm!.dy +
                                      details.delta.dy / height)
                                  .clamp(0.10, 0.92);
                              setState(() => _draggingNorm = Offset(nx, ny));
                            },
                      onPanEnd: widget.onPlayerMoved == null
                          ? null
                          : (_) {
                              final finalPos = _draggingNorm;
                              widget.onDraggingChanged?.call(false);
                              setState(() {
                                _draggingId = null;
                                _draggingNorm = null;
                              });
                              if (finalPos != null) {
                                widget.onPlayerMoved!(
                                  p.id,
                                  finalPos.dx,
                                  finalPos.dy,
                                );
                              }
                            },
                      onPanCancel: widget.onPlayerMoved == null
                          ? null
                          : () {
                              widget.onDraggingChanged?.call(false);
                              setState(() {
                                _draggingId = null;
                                _draggingNorm = null;
                              });
                            },
                      child: AnimatedScale(
                        scale: isDragging ? 1.18 : (isSelected ? 1.10 : 1.0),
                        duration: const Duration(milliseconds: 110),
                        child: SizedBox(
                          width: 68,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? const Color(0xFFFACC15)
                                      : (p.isUser
                                          ? const Color(0xFFFACC15)
                                          : const Color(0xFF0F172A)),
                                  border: Border.all(
                                    color: isSelected || isDragging
                                        ? Colors.white
                                        : (p.estaLesionado
                                            ? const Color(0xFFEF4444)
                                            : (p.estaSuspenso
                                                ? const Color(0xFFF59E0B)
                                                : energyColor)),
                                    width: isSelected || isDragging ? 2.8 : 2,
                                  ),
                                  boxShadow: isDragging
                                      ? const [
                                          BoxShadow(
                                            color: Colors.black54,
                                            blurRadius: 8,
                                          )
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  '${p.overall}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: (isSelected || p.isUser)
                                        ? Colors.black
                                        : Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFFACC15)
                                      : Colors.black54,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  shortName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color:
                                        isSelected ? Colors.black : Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: SizedBox(
                                  width: 36,
                                  height: 3.5,
                                  child: LinearProgressIndicator(
                                    value: (p.energia / 100).clamp(0.0, 1.0),
                                    backgroundColor: Colors.black45,
                                    valueColor:
                                        AlwaysStoppedAnimation(energyColor),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TacticalLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Rect.fromLTWH(8, 8, size.width - 16, size.height - 16), p);
    canvas.drawLine(
      Offset(8, size.height / 2),
      Offset(size.width - 8, size.height / 2),
      p,
    );
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 38, p);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.26, 8, size.width * 0.48, 42),
      p,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.26, size.height - 50, size.width * 0.48, 42),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
