class EstatisticasJogador {
  final String jogadorId; // Usaremos o número do jogador como ID (em formato String)
  final int jogos;
  final int golos;
  final int assistencias;
  final int amarelos;
  final int vermelhos;
  final int minutos;

  const EstatisticasJogador({
    required this.jogadorId,
    this.jogos = 0,
    this.golos = 0,
    this.assistencias = 0,
    this.amarelos = 0,
    this.vermelhos = 0,
    this.minutos = 0,
  });

  EstatisticasJogador copyWith({
    String? jogadorId,
    int? jogos,
    int? golos,
    int? assistencias,
    int? amarelos,
    int? vermelhos,
    int? minutos,
  }) {
    return EstatisticasJogador(
      jogadorId: jogadorId ?? this.jogadorId,
      jogos: jogos ?? this.jogos,
      golos: golos ?? this.golos,
      assistencias: assistencias ?? this.assistencias,
      amarelos: amarelos ?? this.amarelos,
      vermelhos: vermelhos ?? this.vermelhos,
      minutos: minutos ?? this.minutos,
    );
  }

  // Serializar para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'jogadorId': jogadorId,
      'jogos': jogos,
      'golos': golos,
      'assistencias': assistencias,
      'amarelos': amarelos,
      'vermelhos': vermelhos,
      'minutos': minutos,
    };
  }

  // Criar a partir de JSON (Map)
  factory EstatisticasJogador.fromJson(Map<String, dynamic> json) {
    return EstatisticasJogador(
      jogadorId: json['jogadorId'] as String,
      jogos: (json['jogos'] ?? 0) as int,
      golos: (json['golos'] ?? 0) as int,
      assistencias: (json['assistencias'] ?? 0) as int,
      amarelos: (json['amarelos'] ?? 0) as int,
      vermelhos: (json['vermelhos'] ?? 0) as int,
      minutos: (json['minutos'] ?? 0) as int,
    );
  }
}
