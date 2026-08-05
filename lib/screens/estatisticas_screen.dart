import 'package:flutter/material.dart';
import '../models/jogador.dart';
import '../models/estatisticas_jogador.dart';

class EstatisticasScreen extends StatelessWidget {
  final List<Jogador> plantel;
  final List<EstatisticasJogador> estatisticas;
  final Function(String jogadorId, String statType, int newValue) onStatChanged;

  const EstatisticasScreen({
    super.key,
    required this.plantel,
    required this.estatisticas,
    required this.onStatChanged,
  });

  EstatisticasJogador _getStatsForPlayer(String id) {
    return estatisticas.firstWhere(
      (e) => e.jogadorId == id,
      orElse: () => EstatisticasJogador(jogadorId: id),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Calcular Rankings
    // Top Marcadores (ordenado por golos)
    final topMarcadores = List<Jogador>.from(plantel);
    topMarcadores.sort((a, b) {
      final statsA = _getStatsForPlayer(a.numero.toString());
      final statsB = _getStatsForPlayer(b.numero.toString());
      final compareGolos = statsB.golos.compareTo(statsA.golos);
      if (compareGolos != 0) return compareGolos;
      return statsB.assistencias.compareTo(statsA.assistencias); // Desempate por assistências
    });

    // Top Assistências (ordenado por assistências)
    final topAssistencias = List<Jogador>.from(plantel);
    topAssistencias.sort((a, b) {
      final statsA = _getStatsForPlayer(a.numero.toString());
      final statsB = _getStatsForPlayer(b.numero.toString());
      final compareAssists = statsB.assistencias.compareTo(statsA.assistencias);
      if (compareAssists != 0) return compareAssists;
      return statsB.golos.compareTo(statsA.golos); // Desempate por golos
    });

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Estatísticas'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.leaderboard), text: 'Rankings'),
              Tab(icon: Icon(Icons.edit_note), text: 'Editar Métricas'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Separador 1: Rankings
            _buildRankingsTab(context, topMarcadores, topAssistencias),

            // Separador 2: Editar Métricas
            _buildEditStatsTab(context),
          ],
        ),
      ),
    );
  }

  // Widget para a aba de Rankings
  Widget _buildRankingsTab(
    BuildContext context,
    List<Jogador> topMarcadores,
    List<Jogador> topAssistencias,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Secção Melhores Marcadores
          Row(
            children: [
              Icon(Icons.sports_soccer, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Melhores Marcadores',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topMarcadores.take(5).length,
              separatorBuilder: (c, i) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final jogador = topMarcadores[index];
                final stats = _getStatsForPlayer(jogador.numero.toString());
                final position = index + 1;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: position == 1
                        ? Colors.amber.shade100
                        : position == 2
                            ? Colors.grey.shade200
                            : position == 3
                                ? Colors.orange.shade100
                                : Theme.of(context).colorScheme.surface,
                    child: Text(
                      '$positionº',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: position == 1
                            ? Colors.amber.shade900
                            : position == 2
                                ? Colors.grey.shade800
                                : position == 3
                                    ? Colors.orange.shade900
                                    : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  title: Text(
                    jogador.nome,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('#${jogador.numero} - ${jogador.posicao}'),
                  trailing: Badge(
                    label: Text(
                      '${stats.golos} Golos',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    largeSize: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Secção Top Assistências
          Row(
            children: [
              Icon(Icons.star, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 8),
              Text(
                'Líderes em Assistências',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topAssistencias.take(5).length,
              separatorBuilder: (c, i) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final jogador = topAssistencias[index];
                final stats = _getStatsForPlayer(jogador.numero.toString());
                final position = index + 1;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: position == 1
                        ? Colors.amber.shade100
                        : Theme.of(context).colorScheme.surface,
                    child: Text(
                      '$positionº',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: position == 1
                            ? Colors.amber.shade900
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  title: Text(
                    jogador.nome,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('#${jogador.numero} - ${jogador.posicao}'),
                  trailing: Badge(
                    label: Text(
                      '${stats.assistencias} Assist.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    largeSize: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    backgroundColor: Theme.of(context).colorScheme.secondary,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Widget para a aba de Edição de Estatísticas
  Widget _buildEditStatsTab(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: plantel.length,
      itemBuilder: (context, index) {
        final jogador = plantel[index];
        final stats = _getStatsForPlayer(jogador.numero.toString());

        return Card(
          margin: const EdgeInsets.only(bottom: 12.0),
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                '#${jogador.numero}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            title: Text(
              jogador.nome,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(jogador.posicao),
            children: [
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildStatEditRow(context, 'Jogos', stats.jogos, (val) {
                      onStatChanged(jogador.numero.toString(), 'jogos', val);
                    }),
                    _buildStatEditRow(context, 'Golos ⚽', stats.golos, (val) {
                      onStatChanged(jogador.numero.toString(), 'golos', val);
                    }),
                    _buildStatEditRow(context, 'Assistências 🎯', stats.assistencias, (val) {
                      onStatChanged(jogador.numero.toString(), 'assistencias', val);
                    }),
                    _buildStatEditRow(context, 'Cartões Amarelos 🟨', stats.amarelos, (val) {
                      onStatChanged(jogador.numero.toString(), 'amarelos', val);
                    }),
                    _buildStatEditRow(context, 'Cartões Vermelhos 🟥', stats.vermelhos, (val) {
                      onStatChanged(jogador.numero.toString(), 'vermelhos', val);
                    }),
                    _buildStatEditRow(context, 'Minutos Jogados ⏱️', stats.minutos, (val) {
                      onStatChanged(jogador.numero.toString(), 'minutos', val);
                    }, step: 10), // Incremento de 10 minutos
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Row com botões + e - para alterar as estatísticas
  Widget _buildStatEditRow(
    BuildContext context,
    String label,
    int value,
    Function(int newValue) onChanged, {
    int step = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                color: Theme.of(context).colorScheme.error,
                onPressed: value > 0 ? () => onChanged(value - step) : null,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 40),
                alignment: Alignment.center,
                child: Text(
                  '$value',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: Theme.of(context).colorScheme.primary,
                onPressed: () => onChanged(value + step),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
