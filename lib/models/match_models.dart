enum MiniGameType {
  remate,
  livre,
  penalti,
  passe,
  duelo,
  canto,
  drible,
  umContraUm;

  String get title {
    switch (this) {
      case MiniGameType.remate:
        return 'Oportunidade de Golo';
      case MiniGameType.livre:
        return 'Livre Direto';
      case MiniGameType.penalti:
        return 'Grande Penalidade';
      case MiniGameType.passe:
        return 'Passe de Rotura';
      case MiniGameType.duelo:
        return 'Duelo Defensivo';
      case MiniGameType.canto:
        return 'Canto / Cruzamento';
      case MiniGameType.drible:
        return 'Drible 1 contra 1';
      case MiniGameType.umContraUm:
        return 'Isolado c/ Guarda-Redes';
    }
  }
}

class Fixture {
  final int jornada;
  final String homeTeamId;
  final String awayTeamId;
  final int? homeGoals;
  final int? awayGoals;
  final bool played;

  const Fixture({
    required this.jornada,
    required this.homeTeamId,
    required this.awayTeamId,
    this.homeGoals,
    this.awayGoals,
    this.played = false,
  });

  Fixture copyWith({
    int? jornada,
    String? homeTeamId,
    String? awayTeamId,
    int? homeGoals,
    int? awayGoals,
    bool? played,
  }) {
    return Fixture(
      jornada: jornada ?? this.jornada,
      homeTeamId: homeTeamId ?? this.homeTeamId,
      awayTeamId: awayTeamId ?? this.awayTeamId,
      homeGoals: homeGoals ?? this.homeGoals,
      awayGoals: awayGoals ?? this.awayGoals,
      played: played ?? this.played,
    );
  }

  Map<String, dynamic> toJson() => {
        'jornada': jornada,
        'homeTeamId': homeTeamId,
        'awayTeamId': awayTeamId,
        'homeGoals': homeGoals,
        'awayGoals': awayGoals,
        'played': played,
      };

  factory Fixture.fromJson(Map<String, dynamic> json) => Fixture(
        jornada: json['jornada'] as int,
        homeTeamId: json['homeTeamId'] as String,
        awayTeamId: json['awayTeamId'] as String,
        homeGoals: json['homeGoals'] as int?,
        awayGoals: json['awayGoals'] as int?,
        played: json['played'] as bool? ?? false,
      );
}

class MatchEventLog {
  final int minuto;
  final String texto;
  final bool isGoal;
  final bool isUserTeam;

  const MatchEventLog({
    required this.minuto,
    required this.texto,
    this.isGoal = false,
    this.isUserTeam = false,
  });
}

class CareerLogEntry {
  final int jornada;
  final String titulo;
  final String detalhe;

  const CareerLogEntry({
    required this.jornada,
    required this.titulo,
    required this.detalhe,
  });

  Map<String, dynamic> toJson() => {
        'jornada': jornada,
        'titulo': titulo,
        'detalhe': detalhe,
      };

  factory CareerLogEntry.fromJson(Map<String, dynamic> json) => CareerLogEntry(
        jornada: json['jornada'] as int,
        titulo: json['titulo'] as String,
        detalhe: json['detalhe'] as String,
      );
}
