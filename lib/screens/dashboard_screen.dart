import 'package:flutter/material.dart';
import '../models/presenca.dart';
import '../models/convocatoria.dart';
import '../models/estatisticas_jogador.dart';
import '../models/jogador.dart';
import '../services/app_repository.dart';

class DashboardScreen extends StatelessWidget {
  final List<Presenca> presencas;
  final List<Convocatoria> convocatorias;
  final List<EstatisticasJogador> estatisticas;

  const DashboardScreen({
    super.key,
    required this.presencas,
    required this.convocatorias,
    required this.estatisticas,
  });

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    // Calcular estatísticas de presenças
    final totalJogadores = presencas.length;
    final presentes = presencas.where((p) => p.presente).length;
    final ausentes = totalJogadores - presentes;
    final percentagem = totalJogadores > 0 ? (presentes / totalJogadores) * 100 : 0.0;

    // Determinar a próxima convocatória
    final now = DateTime.now();
    final hojeMeiaNoite = DateTime(now.year, now.month, now.day);
    
    Convocatoria? proximaConvocatoria;
    final futuras = convocatorias.where((c) => c.data.isAfter(hojeMeiaNoite) || c.data.year == now.year && c.data.month == now.month && c.data.day == now.day).toList();
    
    if (futuras.isNotEmpty) {
      futuras.sort((a, b) => a.data.compareTo(b.data));
      proximaConvocatoria = futuras.first;
    }

    // Determinar o melhor marcador da equipa
    EstatisticasJogador? melhorMarcadorStats;
    Jogador? melhorMarcadorJogador;

    final comGolos = estatisticas.where((e) => e.golos > 0).toList();
    if (comGolos.isNotEmpty) {
      // Ordenar por golos (decrescente), em caso de empate, usar assistências
      comGolos.sort((a, b) {
        final compareGolos = b.golos.compareTo(a.golos);
        if (compareGolos != 0) return compareGolos;
        return b.assistencias.compareTo(a.assistencias);
      });
      melhorMarcadorStats = comGolos.first;
      
      // Encontrar jogador no plantel correspondente
      for (final p in presencas) {
        if (p.jogador.numero.toString() == melhorMarcadorStats.jogadorId) {
          melhorMarcadorJogador = p.jogador;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Terminar Sessão',
            onPressed: () async {
              final repository = AppRepository();
              await repository.logout();
              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sessão terminada com sucesso!'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Boas-vindas
            Text(
              'Olá, Mister! ⚽',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aqui está o resumo da sua equipa para hoje.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            // Mini Painel de Estatísticas
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Plantel',
                    '$totalJogadores',
                    Icons.people,
                    Theme.of(context).colorScheme.primaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Treinos',
                    '3',
                    Icons.fitness_center,
                    Theme.of(context).colorScheme.secondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Jogos',
                    '3',
                    Icons.emoji_events,
                    Theme.of(context).colorScheme.tertiaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Cartão das Presenças do último treino
            Text(
              'Presenças do último treino',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            Icons.check_circle_outline,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chamada Efetuada',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'Resumo das presenças em tempo real',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildPresenceMiniStat('Presentes', '$presentes', Colors.green),
                        _buildPresenceMiniStat('Ausentes', '$ausentes', Colors.red),
                        _buildPresenceMiniStat(
                          'Taxa',
                          '${percentagem.toStringAsFixed(0)}%',
                          Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Cartão do Melhor Marcador (NOVO)
            Text(
              'Melhor Marcador da Equipa',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: melhorMarcadorJogador != null && melhorMarcadorStats != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                                child: Text(
                                  '#${melhorMarcadorJogador.numero}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      melhorMarcadorJogador.nome,
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      melhorMarcadorJogador.posicao,
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildPresenceMiniStat('Golos', '${melhorMarcadorStats.golos}', Colors.green),
                              _buildPresenceMiniStat('Assists.', '${melhorMarcadorStats.assistencias}', Colors.blue),
                              _buildPresenceMiniStat('Jogos', '${melhorMarcadorStats.jogos}', Colors.grey),
                              _buildPresenceMiniStat(
                                'Média',
                                melhorMarcadorStats.jogos > 0
                                    ? (melhorMarcadorStats.golos / melhorMarcadorStats.jogos).toStringAsFixed(1)
                                    : '${melhorMarcadorStats.golos}',
                                Theme.of(context).colorScheme.primary,
                              ),
                            ],
                          ),
                        ],
                      )
                    : const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.sports_soccer, size: 36, color: Colors.grey),
                              SizedBox(height: 8),
                              Text(
                                'Sem golos registados',
                                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),

            // Cartão da Próxima Convocatória
            Text(
              'Próxima Convocatória',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: proximaConvocatoria != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                                child: Icon(
                                  Icons.assignment,
                                  color: Theme.of(context).colorScheme.onTertiaryContainer,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'vs. ${proximaConvocatoria.adversario}',
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      'Jogo agendado para ${_formatDate(proximaConvocatoria.data)}',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildPresenceMiniStat(
                                'Convocados',
                                '${proximaConvocatoria.jogadores.length}',
                                Theme.of(context).colorScheme.primary,
                              ),
                              _buildPresenceMiniStat(
                                'Ausentes',
                                '${totalJogadores - proximaConvocatoria.jogadores.length}',
                                Theme.of(context).colorScheme.outline,
                              ),
                            ],
                          ),
                        ],
                      )
                    : const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.assignment_late_outlined, size: 36, color: Colors.grey),
                              SizedBox(height: 8),
                              Text(
                                'Nenhuma convocatória agendada',
                                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),

            // Cartão do Próximo Treino
            Text(
              'Próxima Atividade',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primary.withAlpha(26),
                          child: Icon(
                            Icons.sports_soccer,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Próximo Treino',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'Tática & Finalização',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 18, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(width: 8),
                        const Text('Quarta-feira, 20:00'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 18, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(width: 8),
                        const Text('Campo das Salésias'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Cartão do Próximo Jogo
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.secondary.withAlpha(26),
                          child: Icon(
                            Icons.emoji_events,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Próximo Jogo',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'vs. GD Estoril Amadores',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 18, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(width: 8),
                        const Text('Domingo, 15:00'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 18, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(width: 8),
                        const Text('Campo de Santo Amaro (Fora)'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresenceMiniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color backgroundColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurface),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
