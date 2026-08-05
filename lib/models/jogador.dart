import 'package:flutter/material.dart';

class Jogador {
  final String nome;
  final int numero;
  final String posicao;
  final String status;
  final Color statusColor;

  const Jogador({
    required this.nome,
    required this.numero,
    required this.posicao,
    this.status = 'Titular',
    this.statusColor = Colors.green,
  });

  // Serializar Jogador para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'numero': numero,
      'posicao': posicao,
      'status': status,
      'statusColor': statusColor.toARGB32(),
    };
  }

  // Criar Jogador a partir de JSON (Map)
  factory Jogador.fromJson(Map<String, dynamic> json) {
    return Jogador(
      nome: json['nome'] as String,
      numero: json['numero'] as int,
      posicao: json['posicao'] as String,
      status: (json['status'] ?? 'Titular') as String,
      statusColor: Color((json['statusColor'] ?? Colors.green.toARGB32()) as int),
    );
  }
}
