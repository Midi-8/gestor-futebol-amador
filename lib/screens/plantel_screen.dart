import 'package:flutter/material.dart';

class Jogador {
  final String nome;
  final String posicao;
  final int numero;
  final String status;
  final Color statusColor;

  const Jogador({
    required this.nome,
    required this.posicao,
    required this.numero,
    required this.status,
    required this.statusColor,
  });
}

class PlantelScreen extends StatelessWidget {
  const PlantelScreen({super.key});

  final List<Jogador> jogadores = const [
    Jogador(
      nome: 'João Silva',
      posicao: 'Guarda-redes',
      numero: 1,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'Pedro Santos',
      posicao: 'Defesa Central',
      numero: 4,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'Miguel Marques',
      posicao: 'Médio Centro',
      numero: 8,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'André Costa',
      posicao: 'Extremo Esquerdo',
      numero: 10,
      status: 'Lesionado',
      statusColor: Colors.red,
    ),
    Jogador(
      nome: 'Ricardo Pereira',
      posicao: 'Ponta de Lança',
      numero: 9,
      status: 'Titular',
      statusColor: Colors.green,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plantel'),
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16.0),
        itemCount: jogadores.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final jogador = jogadores[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
            child: ListTile(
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
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: jogador.statusColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: jogador.statusColor.withAlpha(128),
                  ),
                ),
                child: Text(
                  jogador.status,
                  style: TextStyle(
                    color: jogador.statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
