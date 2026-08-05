import 'package:flutter/material.dart';
import '../models/presenca.dart';

class PresencasScreen extends StatelessWidget {
  final List<Presenca> presencas;
  final Function(int index, bool value) onPresencaChanged;

  const PresencasScreen({
    super.key,
    required this.presencas,
    required this.onPresencaChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Calcular estatísticas
    final totalJogadores = presencas.length;
    final presentes = presencas.where((p) => p.presente).length;
    final ausentes = totalJogadores - presentes;
    final percentagem = totalJogadores > 0 ? (presentes / totalJogadores) * 100 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presenças'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Informações do Treino Fictício
          Card(
            margin: const EdgeInsets.all(16.0),
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.fitness_center,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Treino de Tática e Finalização',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hoje às 20:00 - Campo das Salésias',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),

          // Painel de Estatísticas
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatTile(
                    context,
                    'Total',
                    '$totalJogadores',
                    Theme.of(context).colorScheme.surfaceContainerHigh,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatTile(
                    context,
                    'Presentes',
                    '$presentes',
                    Colors.green.withAlpha(26),
                    textColor: Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatTile(
                    context,
                    'Ausentes',
                    '$ausentes',
                    Colors.red.withAlpha(26),
                    textColor: Colors.red,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatTile(
                    context,
                    'Taxa',
                    '${percentagem.toStringAsFixed(0)}%',
                    Theme.of(context).colorScheme.primaryContainer,
                    textColor: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Lista de Jogadores para chamada
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: presencas.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final presenca = presencas[index];
                final jogador = presenca.jogador;

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                  ),
                  child: SwitchListTile(
                    title: Text(
                      jogador.nome,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '#${jogador.numero} - ${jogador.posicao}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    secondary: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Text(
                        '#${jogador.numero}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    value: presenca.presente,
                    onChanged: (bool value) {
                      onPresencaChanged(index, value);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(
    BuildContext context,
    String label,
    String value,
    Color backgroundColor, {
    Color? textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
