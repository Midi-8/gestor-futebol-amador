import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LeaguePositionChart extends StatelessWidget {
  final List<int> positions;
  final int totalTeams;

  const LeaguePositionChart({
    super.key,
    required this.positions,
    required this.totalTeams,
  });

  @override
  Widget build(BuildContext context) {
    if (positions.length < 2) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart, color: AppColors.green, size: 18),
              const SizedBox(width: 6),
              const Text(
                'Evolução na Classificação',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                'Atual: ${positions.last}.º / $totalTeams',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PositionChartPainter(
                  positions: positions,
                  totalTeams: totalTeams,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PositionChartPainter extends CustomPainter {
  final List<int> positions;
  final int totalTeams;

  _PositionChartPainter({
    required this.positions,
    required this.totalTeams,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxPos = totalTeams < 2 ? 2 : totalTeams;
    const padL = 24.0;
    const padR = 10.0;
    const padT = 10.0;
    const padB = 14.0;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    // Linhas de referência: 1.º, meio, último
    for (final frac in [0.0, 0.5, 1.0]) {
      final y = padT + h * frac;
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
    }

    // Labels 1.º e último
    _drawLabel(canvas, '1.º', Offset(0, padT - 6));
    _drawLabel(canvas, '$maxPos.º', Offset(0, padT + h - 6));

    final points = <Offset>[];
    for (int i = 0; i < positions.length; i++) {
      final x = padL + (i / (positions.length - 1)) * w;
      final norm = ((positions[i] - 1) / (maxPos - 1)).clamp(0.0, 1.0);
      final y = padT + norm * h;
      points.add(Offset(x, y));
    }

    // Área suave abaixo da linha
    final areaPath = Path()..moveTo(points.first.dx, padT + h);
    for (final pt in points) {
      areaPath.lineTo(pt.dx, pt.dy);
    }
    areaPath.lineTo(points.last.dx, padT + h);
    areaPath.close();
    canvas.drawPath(
      areaPath,
      Paint()..color = AppColors.greenSoft.withValues(alpha: 0.45),
    );

    // Linha principal
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.green
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    // Pontos
    for (final pt in points) {
      canvas.drawCircle(pt, 3.5, Paint()..color = AppColors.green);
      canvas.drawCircle(pt, 1.5, Paint()..color = Colors.white);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: AppColors.inkMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _PositionChartPainter oldDelegate) =>
      oldDelegate.positions.length != positions.length ||
      oldDelegate.totalTeams != totalTeams;
}
