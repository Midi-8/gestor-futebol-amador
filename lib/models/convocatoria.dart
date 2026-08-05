import 'jogador.dart';

class Convocatoria {
  final String id;
  final String adversario;
  final DateTime data;
  final List<Jogador> jogadores;

  const Convocatoria({
    required this.id,
    required this.adversario,
    required this.data,
    required this.jogadores,
  });

  // Serializar Convocatoria para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'adversario': adversario,
      'data': data.toIso8601String(),
      'jogadores': jogadores.map((j) => j.toJson()).toList(),
    };
  }

  // Criar Convocatoria a partir de JSON (Map)
  factory Convocatoria.fromJson(Map<String, dynamic> json) {
    return Convocatoria(
      id: json['id'] as String,
      adversario: json['adversario'] as String,
      data: DateTime.parse(json['data'] as String),
      jogadores: (json['jogadores'] as List<dynamic>)
          .map((item) => Jogador.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
