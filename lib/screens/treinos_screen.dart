import 'package:flutter/material.dart';

class Treino {
  final String titulo;
  final String descricao;
  final String data;
  final String local;
  final IconData icone;

  const Treino({
    required this.titulo,
    required this.descricao,
    required this.data,
    required this.local,
    required this.icone,
  });
}

class TreinosScreen extends StatelessWidget {
  const TreinosScreen({super.key});

  final List<Treino> treinos = const [
    Treino(
      titulo: 'Tática e Finalização',
      descricao: 'Foco em jogadas ensaiadas e finalizações à baliza.',
      data: 'Quarta-feira, 7 Ago - 20:00',
      local: 'Campo das Salésias',
      icone: Icons.sports_soccer,
    ),
    Treino(
      titulo: 'Físico e Resistência',
      descricao: 'Trabalho de força rápida e corrida de resistência.',
      data: 'Sexta-feira, 9 Ago - 19:30',
      local: 'Parque Florestal Monsanto',
      icone: Icons.fitness_center,
    ),
    Treino(
      titulo: 'Treino de Conjunto',
      descricao: 'Jogo-treino interno de 11 contra 11 para entrosamento.',
      data: 'Terça-feira, 12 Ago - 20:30',
      local: 'Campo das Salésias',
      icone: Icons.people,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Treinos'),
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16.0),
        itemCount: treinos.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final treino = treinos[index];
          return Card(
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
                        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                        child: Icon(
                          treino.icone,
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              treino.titulo,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Text(
                              treino.descricao,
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
                      Icon(Icons.calendar_today, size: 16, color: Theme.of(context).colorScheme.outline),
                      const SizedBox(width: 8),
                      Text(
                        treino.data,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Theme.of(context).colorScheme.outline),
                      const SizedBox(width: 8),
                      Text(
                        treino.local,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
