import 'jogador.dart';

class Presenca {
  final Jogador jogador;
  final bool presente;

  const Presenca({
    required this.jogador,
    required this.presente,
  });

  Presenca copyWith({
    Jogador? jogador,
    bool? presente,
  }) {
    return Presenca(
      jogador: jogador ?? this.jogador,
      presente: presente ?? this.presente,
    );
  }

  // Serializar Presenca para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'jogador': jogador.toJson(),
      'presente': presente,
    };
  }

  // Criar Presenca a partir de JSON (Map)
  factory Presenca.fromJson(Map<String, dynamic> json) {
    return Presenca(
      jogador: Jogador.fromJson(json['jogador'] as Map<String, dynamic>),
      presente: json['presente'] as bool,
    );
  }
}
