import 'package:flutter/material.dart';
import '../data/challenges_data.dart';
import '../models/game_mode.dart';
import '../theme/app_theme.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Modo Desafios'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.shuffle, color: Color(0xFF4ADE80), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'EQUIPAS ALEATÓRIAS • MISSÕES CURTAS',
                            style: TextStyle(
                              color: Color(0xFF4ADE80),
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Entras a meio da época num clube sorteado aleatoriamente, já com pressão real nas últimas jornadas. Cada missão indica se jogas como Treinador (no banco a gerir a equipa) ou como Jogador (em campo a decidir os lances).',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...ChallengesData.scenarios.map((s) {
                  final isManager = s.mode == GameMode.treinador;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isManager
                                    ? AppColors.greenSoft
                                    : const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isManager
                                        ? Icons.assignment_ind
                                        : Icons.directions_run,
                                    size: 13,
                                    color: isManager
                                        ? AppColors.green
                                        : AppColors.blue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isManager
                                        ? 'MISSÃO DE TREINADOR'
                                        : 'MISSÃO DE JOGADOR',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: isManager
                                          ? AppColors.green
                                          : AppColors.blue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${s.jornadasRestantes} jornadas',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.titulo,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16.5,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.subtitulo,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Objetivo: ${s.objetivo}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.inkSecondary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Clube: Sorteado aleatoriamente ao iniciar.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => Navigator.of(context).pop(s),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 20),
                            label: const Text(
                              'ACEITAR DESAFIO',
                              style: TextStyle(fontWeight: FontWeight.w900),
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
}
