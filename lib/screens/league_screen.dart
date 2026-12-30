import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/match_models.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/league_position_chart.dart';

class LeagueScreen extends StatefulWidget {
  final CareerState state;

  const LeagueScreen({super.key, required this.state});

  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  int _tab = 0; // 0 = Classificação, 1 = Calendário, 2 = Rankings

  static const _cupStageNames = [
    '1.ª Eliminatória',
    '2.ª Eliminatória',
    'Oitavos de Final',
    'Quartos de Final',
    'Meias-Finais',
    'Final da Taça',
  ];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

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
        // Navegação interna limpa (Classificação / Calendário / Rankings)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _SegmentBtn(
                label: 'Classificação',
                selected: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              _SegmentBtn(
                label: 'Calendário',
                selected: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              _SegmentBtn(
                label: 'Rankings',
                selected: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_tab == 0) _buildTableTab(state),
        if (_tab == 1) _buildCalendarTab(state),
        if (_tab == 2) _buildRankingsTab(state),
      ],
    );
  }

  Widget _buildTableTab(CareerState state) {
    final table = state.tabelaClassificativa;
    final lastPlayedRound = state.epocaTerminada
        ? state.totalJornadas
        : (state.jornadaAtual - 1);
    final recentFixtures = lastPlayedRound >= 1
        ? state.calendario
            .where((f) => f.jornada == lastPlayedRound && f.played)
            .toList()
        : <Fixture>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          const SizedBox(height: 16),
          _buildCupProgressCard(state, state.tacaDistrital!),
        ],
        if (recentFixtures.isNotEmpty) ...[
          const SizedBox(height: 18),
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

  Widget _buildCupProgressCard(CareerState state, CupRoundState cup) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amberSoft.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: AppColors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Taça ${state.associacaoNome} (6 Eliminatórias)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      cup.campeaoTaca
                          ? 'CAMPEÃO DA TAÇA DISTRITAL!'
                          : (cup.eliminado
                              ? 'Eliminado na fase: ${cup.faseNome}'
                              : '${cup.faseNome} • Adversário: ${cup.opponentTeamName} (${cup.isHome ? "Casa" : "Fora"})'),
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
          const SizedBox(height: 10),
          Row(
            children: List.generate(CupRoundState.totalFases, (idx) {
              final passed = cup.campeaoTaca || idx < cup.faseIndex;
              final current = !cup.campeaoTaca && !cup.eliminado && idx == cup.faseIndex;
              final failedHere = cup.eliminado && idx == cup.faseIndex;
              final color = passed
                  ? AppColors.green
                  : (failedHere
                      ? AppColors.red
                      : (current ? AppColors.amber : AppColors.border));
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: idx < 5 ? 4 : 0),
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 4),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1.ª Elim.', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
              Text('2.ª', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
              Text('Oit.', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
              Text('Quar.', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
              Text('Meias', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
              Text('Final', style: TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarTab(CareerState state) {
    final total = state.totalJornadas;
    final cupRounds = GameEngine.cupTriggerRounds(total);
    final cup = state.tacaDistrital;
    final userFixtures = state.calendario
        .where((f) =>
            f.homeTeamId == state.userTeamId ||
            f.awayTeamId == state.userTeamId)
        .toList()
      ..sort((a, b) => a.jornada.compareTo(b.jornada));

    final items = <_CalendarEntry>[];
    for (int j = 1; j <= total; j++) {
      // Eliminatória da Taça agendada para esta jornada
      final cupIdx = cupRounds.indexOf(j);
      if (cupIdx != -1) {
        final sched = MatchScheduleHelper.scheduleForCupRound(
          epoca: state.epoca,
          triggerRound: j,
          totalJornadas: total,
          faseIndex: cupIdx,
        );
        String statusText = 'Por sortear';
        String oppLabel = 'Adversário a definir';
        bool isActive = false;
        bool isPast = false;
        if (cup != null) {
          if (cup.campeaoTaca) {
            statusText = 'Vencida';
            isPast = true;
          } else if (cupIdx < cup.faseIndex) {
            statusText = 'Apurado';
            isPast = true;
          } else if (cupIdx == cup.faseIndex) {
            oppLabel = '${cup.opponentTeamName} (${cup.isHome ? "C" : "F"})';
            if (cup.eliminado) {
              statusText = 'Eliminado';
              isPast = true;
            } else if (cup.eliminatoriaPendente) {
              statusText = 'POR JOGAR';
              isActive = true;
            } else {
              statusText = 'Agendado';
            }
          } else if (cup.eliminado) {
            statusText = 'Fora da Taça';
            isPast = true;
          }
        }
        items.add(_CalendarEntry(
          competition: 'TAÇA • ${_cupStageNames[cupIdx]}',
          dateTime: sched,
          opponent: oppLabel,
          isHome: cup != null && cupIdx == cup.faseIndex ? cup.isHome : null,
          resultOrStatus: statusText,
          isCup: true,
          isCurrent: isActive,
          isPlayed: isPast,
        ));
      }

      // Jogo do campeonato desta jornada
      Fixture? fx;
      for (final f in userFixtures) {
        if (f.jornada == j) {
          fx = f;
          break;
        }
      }
      if (fx != null) {
        final isHome = fx.homeTeamId == state.userTeamId;
        final opp = state.teamById(isHome ? fx.awayTeamId : fx.homeTeamId);
        final sched = MatchScheduleHelper.scheduleForLeagueRound(
          epoca: state.epoca,
          jornada: j,
          totalJornadas: total,
          homeTeamId: fx.homeTeamId,
        );
        final isCurrent = !state.epocaTerminada && j == state.jornadaAtual;
        String status;
        if (fx.played) {
          final ug = isHome ? (fx.homeGoals ?? 0) : (fx.awayGoals ?? 0);
          final og = isHome ? (fx.awayGoals ?? 0) : (fx.homeGoals ?? 0);
          final tag = ug > og ? 'V' : (ug == og ? 'E' : 'D');
          status = '$ug - $og ($tag)';
        } else if (isCurrent) {
          status = 'PRÓXIMO';
        } else {
          status = isHome ? 'Casa' : 'Fora';
        }
        items.add(_CalendarEntry(
          competition: 'Liga • J$j',
          dateTime: sched,
          opponent: opp.nome,
          isHome: isHome,
          resultOrStatus: status,
          isCup: false,
          isCurrent: isCurrent,
          isPlayed: fx.played,
        ));
      } else {
        final sched = MatchScheduleHelper.scheduleForLeagueRound(
          epoca: state.epoca,
          jornada: j,
          totalJornadas: total,
          homeTeamId: 'bye_$j',
        );
        items.add(_CalendarEntry(
          competition: 'Liga • J$j',
          dateTime: sched,
          opponent: 'Jornada de Folga',
          isHome: null,
          resultOrStatus: j < state.jornadaAtual ? 'Cumprida' : 'Folga',
          isCup: false,
          isCurrent: !state.epocaTerminada && j == state.jornadaAtual,
          isPlayed: j < state.jornadaAtual,
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              Icon(Icons.calendar_month, color: AppColors.green, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Horários típicos distritais: Dom 15:00/15:30/16:00 • Sáb 15:00/17:00 • Taça à Qua 20:30 ou Dom.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...items.map((item) {
          final bg = item.isCurrent
              ? (item.isCup
                  ? AppColors.amberSoft.withValues(alpha: 0.45)
                  : AppColors.greenTint)
              : AppColors.surface;
          final border = item.isCurrent
              ? (item.isCup ? AppColors.amber : AppColors.green)
              : AppColors.border;
          return Container(
            margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: item.isCurrent ? 1.4 : 1),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.dateTime.labelCompleto,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: item.isCup ? AppColors.amber : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.competition,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.inkMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      if (item.isHome != null)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: item.isHome!
                                ? AppColors.greenSoft
                                : AppColors.border.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.isHome! ? 'C' : 'F',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: item.isHome!
                                  ? AppColors.green
                                  : AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          item.opponent,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                item.isCurrent ? FontWeight.w800 : FontWeight.w600,
                            color: item.isPlayed
                                ? AppColors.inkSecondary
                                : AppColors.ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  item.resultOrStatus,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: item.isCurrent
                        ? (item.isCup ? AppColors.amber : AppColors.green)
                        : (item.isPlayed
                            ? AppColors.ink
                            : AppColors.inkMuted),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRankingsTab(CareerState state) {
    final scorers = <(String, String, String, int)>[];
    final assisters = <(String, String, String, int)>[];
    final tacklers = <(String, String, String, int)>[];

    for (final t in state.equipas) {
      for (final p in t.plantel) {
        if (p.golos > 0) {
          scorers.add((p.nome, t.sigla, p.posicao.shortLabel, p.golos));
        }
        if (p.assistencias > 0) {
          assisters.add((p.nome, t.sigla, p.posicao.shortLabel, p.assistencias));
        }
        if (p.cortes > 0) {
          tacklers.add((p.nome, t.sigla, p.posicao.shortLabel, p.cortes));
        }
      }
    }
    scorers.sort((a, b) => b.$4.compareTo(a.$4));
    assisters.sort((a, b) => b.$4.compareTo(a.$4));
    tacklers.sort((a, b) => b.$4.compareTo(a.$4));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRankingSection('Melhores Marcadores', 'golos', scorers),
        const SizedBox(height: 16),
        _buildRankingSection('Reis das Assistências', 'assist.', assisters),
        const SizedBox(height: 16),
        _buildRankingSection('Muralhas Defensivas (Cortes)', 'cortes', tacklers),
      ],
    );
  }

  Widget _buildRankingSection(
    String title,
    String unit,
    List<(String, String, String, int)> entries,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          const Text(
            'Ainda sem registos nesta época.',
            style: TextStyle(color: AppColors.inkMuted, fontSize: 12.5),
          )
        else
          ...List.generate(entries.take(8).length, (idx) {
            final e = entries[idx];
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      '${e.$1} (${e.$2} • ${e.$3})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${e.$4} $unit',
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
      ],
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarEntry {
  final String competition;
  final MatchDateTimeInfo dateTime;
  final String opponent;
  final bool? isHome;
  final String resultOrStatus;
  final bool isCup;
  final bool isCurrent;
  final bool isPlayed;

  const _CalendarEntry({
    required this.competition,
    required this.dateTime,
    required this.opponent,
    required this.isHome,
    required this.resultOrStatus,
    required this.isCup,
    required this.isCurrent,
    required this.isPlayed,
  });
}
