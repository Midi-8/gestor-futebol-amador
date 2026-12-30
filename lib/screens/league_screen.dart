import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../theme/app_theme.dart';
import '../widgets/league_position_chart.dart';

class LeagueScreen extends StatelessWidget {
  final CareerState state;

  const LeagueScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final table = state.tabelaClassificativa;
    final lastPlayedRound = state.epocaTerminada
        ? state.totalJornadas
        : (state.jornadaAtual - 1);
    final recentFixtures = lastPlayedRound >= 1
        ? state.calendario
            .where((f) => f.jornada == lastPlayedRound && f.played)
            .toList()
        : [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${state.associacaoNome} • ${state.competicaoLabel}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Época ${state.epoca} • Top 2: Subida • Últimos 2: Descida',
          style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
        ),
        const SizedBox(height: 12),
        if (state.historicoPosicoes.length >= 2) ...[
          LeaguePositionChart(
            positions: state.historicoPosicoes,
            totalTeams: state.equipas.length,
          ),
          const SizedBox(height: 12),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text('#',
                          style: TextStyle(
                              color: AppColors.inkMuted, fontSize: 12)),
                    ),
                    Expanded(
                      child: Text('Clube',
                          style: TextStyle(
                              color: AppColors.inkMuted, fontSize: 12)),
                    ),
                    SizedBox(
                      width: 28,
                      child: Text('J',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.inkMuted, fontSize: 12)),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text('DG',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.inkMuted, fontSize: 12)),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text('PTS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: AppColors.inkMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          )),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              ...List.generate(table.length, (i) {
                final team = table[i];
                final isUser = team.id == state.userTeamId;
                final pos = i + 1;
                Color? zoneColor;
                if (pos <= 2) {
                  zoneColor = AppColors.green;
                } else if (pos >= table.length - 1) {
                  zoneColor = AppColors.red;
                }

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.greenTint : Colors.transparent,
                    border: Border(
                      left: BorderSide(
                        color: zoneColor ?? Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(
                          '$pos',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: zoneColor ?? AppColors.inkSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          team.nome,
                          style: TextStyle(
                            fontWeight:
                                isUser ? FontWeight.w900 : FontWeight.w500,
                            fontSize: 13.5,
                            color: AppColors.ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${team.jogos}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          team.diferencaGolos >= 0
                              ? '+${team.diferencaGolos}'
                              : '${team.diferencaGolos}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${team.pontos}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: AppColors.green,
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
        if (state.tacaDistrital != null) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amberSoft.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: AppColors.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Taça ${state.associacaoNome}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        state.tacaDistrital!.campeaoTaca
                            ? 'CAMPEÃO DA TAÇA DISTRITAL!'
                            : (state.tacaDistrital!.eliminado
                                ? 'Eliminado na fase: ${state.tacaDistrital!.faseNome}'
                                : '${state.tacaDistrital!.faseNome} • Próximo adversário: ${state.tacaDistrital!.opponentTeamName}'),
                        style: const TextStyle(
                          color: AppColors.inkSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Melhores Marcadores',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Builder(builder: (context) {
          final entries = <(String, String, int)>[];
          for (final t in state.equipas) {
            for (final p in t.plantel) {
              if (p.golos > 0) {
                entries.add((p.nome, t.sigla, p.golos));
              }
            }
          }
          entries.sort((a, b) => b.$3.compareTo(a.$3));
          if (entries.isEmpty) {
            return const Text(
              'Ainda sem golos marcados nesta época.',
              style: TextStyle(color: AppColors.inkMuted, fontSize: 12.5),
            );
          }
          return Column(
            children: List.generate(entries.take(8).length, (idx) {
              final e = entries[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${idx + 1}.',
                        style: const TextStyle(
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${e.$1} (${e.$2})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      '${e.$3} golos',
                      style: const TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }),
          );
        }),
        if (recentFixtures.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Resultados da Jornada $lastPlayedRound',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          ...recentFixtures.map((f) {
            final home = state.teamById(f.homeTeamId);
            final away = state.teamById(f.awayTeamId);
            final involvesUser = f.homeTeamId == state.userTeamId ||
                f.awayTeamId == state.userTeamId;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: involvesUser ? AppColors.greenTint : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: involvesUser ? AppColors.green : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      home.nome,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${f.homeGoals} - ${f.awayGoals}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      away.nome,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}
