import 'package:flutter/material.dart';

class Jogo {
  final String adversario;
  final String data;
  final String local;
  final String resultado;
  final String status;
  final Color statusColor;

  const Jogo({
    required this.adversario,
    required this.data,
    required this.local,
    required this.resultado,
    required this.status,
    required this.statusColor,
  });
}

class JogosScreen extends StatelessWidget {
  const JogosScreen({super.key});

  final List<Jogo> jogos = const [
    Jogo(
      adversario: 'GD Estoril Amadores',
      data: 'Domingo, 10 Ago - 15:00',
      local: 'Campo de Santo Amaro (Fora)',
      resultado: '- vs -',
      status: 'Próximo',
      statusColor: Colors.blue,
    ),
    Jogo(
      adversario: 'Real Madrid de Alvalade',
      data: 'Domingo, 3 Ago - 16:00',
      local: 'Campo das Salésias (Casa)',
      resultado: '3 - 1',
      status: 'Vitória',
      statusColor: Colors.green,
    ),
    Jogo(
      adversario: 'FC Vila',
      data: 'Domingo, 27 Jul - 10:00',
      local: 'Estádio Municipal de Vila (Fora)',
      resultado: '2 - 2',
      status: 'Empate',
      statusColor: Colors.orange,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jogos'),
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16.0),
        itemCount: jogos.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final jogo = jogos[index];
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: jogo.statusColor.withAlpha(26),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: jogo.statusColor.withAlpha(128),
                          ),
                        ),
                        child: Text(
                          jogo.status,
                          style: TextStyle(
                            color: jogo.statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        jogo.data,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Gestor FC',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          jogo.resultado,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          jogo.adversario,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on, size: 16, color: Theme.of(context).colorScheme.outline),
                      const SizedBox(width: 6),
                      Text(
                        jogo.local,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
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
