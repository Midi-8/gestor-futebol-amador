import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';

/// Gala de Fim de Época da Associação (Jogador do Ano, Treinador do Ano, Bota de Ouro e Onze Ideal).
class SeasonGalaDialog extends StatelessWidget {
  final CareerState state;
  final SeasonGalaAwards awards;

  const SeasonGalaDialog({
    super.key,
    required this.state,
    required this.awards,
  });

  static Future<void> show(BuildContext context, CareerState state) {
    final awards = GameEngine.buildSeasonGalaAwards(state);
    return showDialog<void>(
      context: context,
      builder: (_) => SeasonGalaDialog(state: state, awards: awards),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.ink, width: 1.8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.emoji_events,
                      color: AppColors.green, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GALA DE FIM DE ÉPOCA • ÉPOCA ${state.epoca}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: AppColors.green,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          '${state.associacaoNome} • ${state.divisao}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 14),
              _AwardRow(
                icon: Icons.star,
                label: 'JOGADOR DO ANO',
                winner: awards.jogadorDoAno,
                detail: awards.jogadorDoAnoDetalhe,
              ),
              const SizedBox(height: 10),
              _AwardRow(
                icon: Icons.sports,
                label: 'TREINADOR DO ANO',
                winner: awards.treinadorDoAno,
                detail: awards.treinadorDoAnoDetalhe,
              ),
              const SizedBox(height: 10),
              _AwardRow(
                icon: Icons.sports_soccer,
                label: 'BOTA DE OURO',
                winner: awards.botaDeOuro,
                detail: awards.botaDeOuroDetalhe,
              ),
              const SizedBox(height: 14),
              const Text(
                'ONZE IDEAL DA SÉRIE',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: awards.onzeIdeal.map((entry) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      entry,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Fechar Gala'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AwardRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String winner;
  final String detail;

  const _AwardRow({
    required this.icon,
    required this.label,
    required this.winner,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.greenSoft,
            child: Icon(icon, size: 17, color: AppColors.green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppColors.inkMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  winner,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
