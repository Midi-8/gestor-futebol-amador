import 'package:flutter/material.dart';
import '../models/game_mode.dart';
import '../models/player.dart';

class TacticalPitchWidget extends StatelessWidget {
  final Formation formation;
  final List<Player> starters;
  final ValueChanged<Player>? onPlayerTap;

  const TacticalPitchWidget({
    super.key,
    required this.formation,
    required this.starters,
    this.onPlayerTap,
  });

  List<int> get _lineCounts {
    switch (formation) {
      case Formation.f442:
        return [1, 4, 4, 2];
      case Formation.f433:
        return [1, 4, 3, 3];
      case Formation.f352:
        return [1, 3, 5, 2];
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordered = List<Player>.from(starters)
      ..sort((a, b) => a.posicao.index.compareTo(b.posicao.index));

    final counts = _lineCounts;
    final lines = <List<Player>>[];
    int cursor = 0;
    for (final c in counts) {
      final slice = <Player>[];
      for (int i = 0; i < c && cursor < ordered.length; i++) {
        slice.add(ordered[cursor++]);
      }
      lines.add(slice);
    }

    // Mostrar avançados em cima, guarda-redes em baixo
    final displayLines = lines.reversed.toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 290,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF14532D), Color(0xFF166534), Color(0xFF15803D)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: Colors.white24),
        ),
        child: Stack(
          children: [
            CustomPaint(
              size: const Size(double.infinity, 290),
              painter: _TacticalLinesPainter(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: displayLines.map((row) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: row.map((p) {
                      final energyColor = p.energia >= 70
                          ? const Color(0xFF4ADE80)
                          : (p.energia >= 40
                              ? const Color(0xFFFBBF24)
                              : const Color(0xFFEF4444));
                      final shortName = p.nome.split(' ').last;
                      return GestureDetector(
                        onTap: onPlayerTap != null ? () => onPlayerTap!(p) : null,
                        child: SizedBox(
                          width: 62,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: p.isUser
                                      ? const Color(0xFFFACC15)
                                      : const Color(0xFF0F172A),
                                  border: Border.all(
                                    color: p.estaLesionado
                                        ? const Color(0xFFEF4444)
                                        : energyColor,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  '${p.overall}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: p.isUser ? Colors.black : Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  shortName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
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
                                    valueColor: AlwaysStoppedAnimation(energyColor),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ),
          ],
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
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 34, p);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.28, 8, size.width * 0.44, 38),
      p,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.28, size.height - 46, size.width * 0.44, 38),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
