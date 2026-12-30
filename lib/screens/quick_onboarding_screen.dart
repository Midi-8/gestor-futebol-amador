import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../services/feedback_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pitch_minigame.dart';
import 'new_career_screen.dart';

/// Onboarding jogável em menos de 60 segundos (Fase 6):
/// Lança o utilizador diretamente num penálti decisivo aos 90' e numa primeira
/// decisão de balneário antes da configuração detalhada da carreira.
class QuickOnboardingScreen extends StatefulWidget {
  const QuickOnboardingScreen({super.key});

  @override
  State<QuickOnboardingScreen> createState() => _QuickOnboardingScreenState();
}

class _QuickOnboardingScreenState extends State<QuickOnboardingScreen> {
  MiniGameOutcome? _penaltyOutcome;

  Future<void> _goToNewCareer({
    GameMode? mode,
    int bonusRep = 0,
    String? headline,
  }) async {
    final created = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => NewCareerScreen(
          initialMode: mode,
          onboardingBonusRep: bonusRep,
          onboardingHeadline: headline,
        ),
      ),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final outcome = _penaltyOutcome;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Prólogo Distrital'),
        actions: [
          TextButton(
            onPressed: () {
              FeedbackService.tap();
              _goToNewCareer();
            },
            child: const Text(
              'Saltar Prólogo',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (outcome == null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.sports_soccer,
                            color: Color(0xFF4ADE80), size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MINUTO 90 • FINAL DE PRÉ-ÉPOCA (1-1)',
                                style: TextStyle(
                                  color: Color(0xFF4ADE80),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'A bancada está em silêncio. Toca num canto da baliza para bater o penálti decisivo!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  PitchMiniGame(
                    type: MiniGameType.penalti,
                    pitchType: PitchType.pelado,
                    weather: MatchWeather.noiteFria,
                    skillLevel: 72,
                    minuto: 90,
                    contextText:
                        'Penálti decisivo aos 90 minutos! Aponta com o dedo para o canto da baliza e solta!',
                    onComplete: (res) {
                      if (!mounted) return;
                      setState(() => _penaltyOutcome = res);
                    },
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: outcome.isGoal ? AppColors.green : AppColors.ink,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: outcome.isGoal
                                  ? AppColors.greenSoft
                                  : AppColors.amberSoft,
                              child: Icon(
                                outcome.isGoal
                                    ? Icons.emoji_events
                                    : Icons.shield,
                                color: outcome.isGoal
                                    ? AppColors.green
                                    : AppColors.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    outcome.isGoal
                                        ? 'HERÓI NO PELADO!'
                                        : 'CARÁTER À PROVA!',
                                    style: TextStyle(
                                      color: outcome.isGoal
                                          ? AppColors.green
                                          : AppColors.amber,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  Text(
                                    outcome.isGoal
                                        ? 'A vila explodiu com o teu penálti!'
                                        : 'Falhaste o penálti, mas assumiste a responsabilidade.',
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 12),
                        const Text(
                          'PRIMEIRA DECISÃO NO BALNEÁRIO',
                          style: TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          outcome.isGoal
                              ? 'O presidente chamou-te à parte no túnel: "Com esta frieza, quero-te no nosso projeto esta época! Preferes mandar no banco ou brilhar dentro das quatro linhas?" (+5 Reputação inicial)'
                              : 'O presidente deu-te uma palmada nas costas: "Quem bate é quem tem coragem. Escolhe agora como queres liderar o clube nesta época!" (+2 Reputação inicial)',
                          style: const TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              FeedbackService.tap();
                              _goToNewCareer(
                                mode: GameMode.treinador,
                                bonusRep: outcome.isGoal ? 5 : 2,
                                headline: outcome.isGoal
                                    ? 'Entrada em grande! Novo técnico chega com moral em alta após brilhar na pré-época.'
                                    : 'Coragem no arranque: novo técnico assume o projeto pronto a provar valor.',
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: const Icon(Icons.sports),
                            label: const Text(
                              'ASSUMIR O BANCO (TREINADOR)',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              FeedbackService.tap();
                              _goToNewCareer(
                                mode: GameMode.jogador,
                                bonusRep: outcome.isGoal ? 5 : 2,
                                headline: outcome.isGoal
                                    ? 'Estrela à vista! Reforço decidiu a pré-época da marca de penálti.'
                                    : 'Fome de resposta! Jovem jogador promete redimir-se já na 1.ª jornada.',
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: const Icon(Icons.directions_run),
                            label: const Text(
                              'ENTRAR EM CAMPO (JOGADOR)',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
