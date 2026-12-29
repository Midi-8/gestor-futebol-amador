import 'package:flutter/material.dart';
import '../models/dilemma_event.dart';
import '../theme/app_theme.dart';

class DilemmaCard extends StatelessWidget {
  final DilemmaEvent event;
  final ValueChanged<DilemmaOption> onSelectOption;

  const DilemmaCard({
    super.key,
    required this.event,
    required this.onSelectOption,
  });

  IconData _iconForCategory(String cat) {
    switch (cat.toLowerCase()) {
      case 'balneário':
        return Icons.groups;
      case 'campo':
        return Icons.grass;
      case 'arbitragem':
        return Icons.sports;
      case 'finanças':
        return Icons.euro;
      case 'proposta':
        return Icons.swap_horiz;
      case 'treino':
        return Icons.fitness_center;
      case 'adeptos':
        return Icons.campaign;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ink, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.amberSoft,
                child: Icon(
                  _iconForCategory(event.categoria),
                  color: AppColors.amber,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DILEMA DA SEMANA • ${event.categoria.toUpperCase()}',
                      style: const TextStyle(
                        color: AppColors.amber,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event.titulo,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            event.descricao,
            style: const TextStyle(
              color: AppColors.inkSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          ...event.opcoes.map((opt) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => onSelectOption(opt),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    backgroundColor: AppColors.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.green,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          opt.texto,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
