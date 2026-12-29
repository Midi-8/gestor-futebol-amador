import 'package:flutter/material.dart';
import '../data/distrital_data.dart';
import '../models/career_state.dart';
import '../models/dilemma_event.dart';
import '../models/game_mode.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/dilemma_card.dart';
import '../widgets/status_bars.dart';

class HubScreen extends StatelessWidget {
  final CareerState state;
  final ValueChanged<TrainingIntensity> onTrain;
  final void Function(DilemmaEvent, DilemmaOption) onResolveDilemma;
  final VoidCallback onPlayMatch;
  final VoidCallback onPlayCupMatch;
  final VoidCallback onAdvanceBye;
  final VoidCallback onNextSeason;
  final ValueChanged<String> onSetPromise;
  final ValueChanged<String> onChangePreMatchPlan;

  const HubScreen({
    super.key,
    required this.state,
    required this.onTrain,
    required this.onResolveDilemma,
    required this.onPlayMatch,
    required this.onPlayCupMatch,
    required this.onAdvanceBye,
    required this.onNextSeason,
    required this.onSetPromise,
    required this.onChangePreMatchPlan,
  });

  String _promiseLabel(String key) {
    switch (key) {
      case 'titulo':
        return 'Promessa: Título';
      case 'subida':
        return 'Promessa: Subida / Top 3';
      default:
        return 'Promessa: Manutenção';
    }
  }

  String _effectLabel(String key) {
    switch (key) {
      case 'streaming_local':
        return 'Streaming Local (+€110/casa)';
      case 'caldeirao_casa':
        return 'Caldeirão em Casa (+3 força)';
      case 'staff_fisico':
        return 'Staff Físico (-fadiga/lesões)';
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userTeam = state.userTeam;
    final fixture = state.proximoJogoUsuario;
    final dilemma = DistritalData.findDilemmaById(state.dilemaAtualId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Cabeçalho do Clube / Carreira
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(userTeam.corPrimaria),
                    child: Text(
                      userTeam.sigla,
                      style: TextStyle(
                        color: Color(userTeam.corSecundaria),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userTeam.nome,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${state.associacaoNome} • ${state.competicaoLabel}\nÉpoca ${state.epoca} • Jornada ${state.jornadaAtual}/${state.totalJornadas}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.greenSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '€${state.dinheiro}',
                          style: const TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.posicaoAtual}.º lugar',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rep ${state.reputacao}/100',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (state.promessaEpoca != null ||
                  state.efeitosAtivos.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (state.promessaEpoca != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _promiseLabel(state.promessaEpoca!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.amber,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ...state.efeitosAtivos.map(
                        (ef) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.greenSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _effectLabel(ef),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: StatMeter(
                      label: state.mode == GameMode.treinador
                          ? 'Direção'
                          : 'Treinador',
                      value: state.relacaoDirecao,
                      icon: Icons.business_center,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatMeter(
                      label: state.mode == GameMode.treinador
                          ? 'Balneário'
                          : 'Colegas',
                      value: state.relacaoBalneario,
                      icon: Icons.groups,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatMeter(
                      label: 'Adeptos',
                      value: state.relacaoAdeptos,
                      icon: Icons.campaign,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatMeter(
                      label: 'Energia',
                      value: state.energiaPessoal,
                      icon: Icons.bolt,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Promessa à Direção (início de época)
        if (!state.epocaTerminada && state.promessaEpoca == null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.ink, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.handshake, color: AppColors.amber, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'PROMESSA À DIREÇÃO',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Define o teu objetivo oficial para esta época. Recebes verba imediata, mas se falhares no final a Direção cobra a fatura.',
                  style: TextStyle(color: AppColors.inkSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onSetPromise('titulo'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.amber),
                          backgroundColor: AppColors.amberSoft.withValues(alpha: 0.4),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Column(
                          children: [
                            Text(
                              'Título',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              '+€600',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onSetPromise('subida'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.green),
                          backgroundColor: AppColors.greenTint,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Column(
                          children: [
                            Text(
                              'Top 3',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.green,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              '+€320',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onSetPromise('manutencao'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.blue),
                          backgroundColor: AppColors.blueSoft.withValues(alpha: 0.4),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Column(
                          children: [
                            Text(
                              'Manutenção',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.blue,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '+€120',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Eliminatória da Taça Distrital pendente
        if (!state.epocaTerminada &&
            state.tacaDistrital != null &&
            state.tacaDistrital!.eliminatoriaPendente) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.amberSoft.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.amber, width: 1.3),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events,
                        color: AppColors.amber, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      'TAÇA DISTRITAL • ${state.tacaDistrital!.faseNome.toUpperCase()}',
                      style: const TextStyle(
                        color: AppColors.amber,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${userTeam.nome} vs ${state.tacaDistrital!.opponentTeamName}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onPlayCupMatch,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.sports_soccer),
                    label: const Text(
                      'JOGAR ELIMINATÓRIA DA TAÇA',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Próximo Jogo ou Fim de Época
        if (state.epocaTerminada) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.greenTint,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.green),
            ),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.emoji_events, color: AppColors.green, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'FIM DA ÉPOCA!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Terminaste em ${state.posicaoAtual}.º lugar na ${state.divisao} com ${userTeam.pontos} pontos.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.inkSecondary),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onNextSeason,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.fast_forward),
                    label: const Text(
                      'AVANÇAR PARA A PRÓXIMA ÉPOCA',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (fixture == null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text(
                  'JORNADA ${state.jornadaAtual} • FOLGA',
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'A tua equipa folga nesta jornada (série com número ímpar de clubes). Podes treinar e avançar para recuperar energia.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.inkSecondary, fontSize: 13),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onAdvanceBye,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.skip_next),
                    label: const Text(
                      'AVANÇAR JORNADA DE FOLGA (+15 ENERGIA)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Builder(builder: (context) {
            final home = state.teamById(fixture.homeTeamId);
            final away = state.teamById(fixture.awayTeamId);
            final isDerby = GameEngine().isDerbyMatch(state, fixture);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDerby ? AppColors.amber : AppColors.border,
                  width: isDerby ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isDerby
                            ? 'JORNADA ${fixture.jornada} • DÉRBI (2x BILHETEIRA)'
                            : 'JORNADA ${fixture.jornada}',
                        style: TextStyle(
                          color: isDerby ? AppColors.amber : AppColors.green,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'Campo: ${home.pitchType.label}',
                        style: const TextStyle(
                          color: AppColors.inkMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            CircleAvatar(
                              backgroundColor: Color(home.corPrimaria),
                              child: Text(
                                home.sigla,
                                style: TextStyle(
                                  color: Color(home.corSecundaria),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              home.nome,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              'OVR ${home.forcaEfetiva}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            CircleAvatar(
                              backgroundColor: Color(away.corPrimaria),
                              child: Text(
                                away.sigla,
                                style: TextStyle(
                                  color: Color(away.corSecundaria),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              away.nome,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              'OVR ${away.forcaEfetiva}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (state.bonusProximoJogo != 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      state.bonusProximoJogo > 0
                          ? 'Bónus de preparação ativo: +${state.bonusProximoJogo} força neste jogo!'
                          : 'Penalização ativa: ${state.bonusProximoJogo} força neste jogo.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: state.bonusProximoJogo > 0
                            ? AppColors.green
                            : AppColors.red,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Plano Pré-Jogo',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ('equilibrado', 'Equilibrado'),
                      ('pressao_alta', 'Pressão Alta'),
                      ('bloco_baixo', 'Bloco Baixo'),
                      ('jogo_duro', 'Jogo Duro'),
                    ].map((item) {
                      final selected = state.planoPreJogo == item.$1;
                      return ChoiceChip(
                        label: Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        selected: selected,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => onChangePreMatchPlan(item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onPlayMatch,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.sports_soccer),
                      label: const Text(
                        'JOGAR JORNADA',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 16),

        // Jornal Distrital (Manchetes)
        if (state.manchetes.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.newspaper, color: AppColors.ink, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'JORNAL DISTRITAL',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...state.manchetes.take(3).map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $m',
                        style: const TextStyle(
                            color: AppColors.inkSecondary, fontSize: 12.5),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Dilema da Semana
        if (!state.epocaTerminada && dilemma != null) ...[
          if (!state.dilemaResolvidoEstaSemana)
            DilemmaCard(
              event: dilemma,
              onSelectOption: (opt) => onResolveDilemma(dilemma, opt),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.greenTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.greenSoft),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.green),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Decisão da semana tomada! O impacto já está refletido no clube.',
                      style: TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
        ],

        // Treino Semanal
        if (!state.epocaTerminada) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.fitness_center,
                        color: AppColors.green, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Treino Semanal',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    if (state.treinoFeitoEstaSemana)
                      const Text(
                        'Concluído',
                        style: TextStyle(
                          color: AppColors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (state.treinoFeitoEstaSemana)
                  const Text(
                    'O treino desta semana já foi feito. Pronto para o jogo!',
                    style: TextStyle(
                      color: AppColors.inkSecondary,
                      fontSize: 13,
                    ),
                  )
                else
                  ...TrainingIntensity.values.map((intensity) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => onTrain(intensity),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                intensity.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                intensity.description,
                                style: const TextStyle(
                                  color: AppColors.inkSecondary,
                                  fontSize: 11.5,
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
          ),
        ],
      ],
    );
  }
}
