import 'package:flutter/material.dart';

void main() {
  runApp(const GestorFutebolApp());
}

class GestorFutebolApp extends StatelessWidget {
  const GestorFutebolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestor Futebol',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Gestor Futebol'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '⚽ Bem-vindo!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.sports_soccer),
                  title: const Text('Próximo Treino'),
                  subtitle: const Text('Quarta-feira - 20:00'),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.emoji_events),
                  title: const Text('Próximo Jogo'),
                  subtitle: const Text('Domingo - 15:00'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}