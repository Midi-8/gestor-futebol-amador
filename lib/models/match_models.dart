enum MiniGameType {
  remate,
  livre,
  penalti,
  passe,
  duelo,
  canto,
  drible,
  umContraUm,
  cabeceamento,
  volei,
  defesaGr,
  intercecao;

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
      case MiniGameType.cabeceamento:
        return 'Cabeceamento de Canto';
      case MiniGameType.volei:
        return 'Remate de Primeira';
      case MiniGameType.defesaGr:
        return 'Defesa Decisiva';
      case MiniGameType.intercecao:
        return 'Corte e Contra-Ataque';
    }
  }
}

enum MatchWeather {
  sol,
  chuva,
  vento,
  noiteFria;

  String get label {
    switch (this) {
      case MatchWeather.sol:
        return 'Sol';
      case MatchWeather.chuva:
        return 'Chuva';
      case MatchWeather.vento:
        return 'Vento Forte';
      case MatchWeather.noiteFria:
        return 'Noite Fria';
    }
  }

  String get shortNote {
    switch (this) {
      case MatchWeather.sol:
        return 'Tarde limpa e relvado rápido';
      case MatchWeather.chuva:
        return 'Relvado escorregadio, bola ganha velocidade';
      case MatchWeather.vento:
        return 'Rajadas fortes afetam remates e cruzamentos';
      case MatchWeather.noiteFria:
        return 'Ambiente pesado sob os holofotes';
    }
  }

  double get windMultiplier {
    switch (this) {
      case MatchWeather.sol:
        return 0.7;
      case MatchWeather.chuva:
        return 1.1;
      case MatchWeather.vento:
        return 1.8;
      case MatchWeather.noiteFria:
        return 1.0;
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

class MatchDateTimeInfo {
  final String diaSemana; // 'Dom', 'Sáb', 'Qua'
  final String dataCurta; // '14 Set'
  final String hora; // '15:00', '15:30', '16:00', '17:00', '20:30'
  final bool isNoite;

  const MatchDateTimeInfo({
    required this.diaSemana,
    required this.dataCurta,
    required this.hora,
    this.isNoite = false,
  });

  String get labelCompleto => '$diaSemana, $dataCurta • $hora';
}

class MatchScheduleHelper {
  static const List<String> _meses = [
    'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
    'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
  ];
  static const List<String> _diasSemana = [
    'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom',
  ];

  /// Gera data e hora realista de futebol distrital sénior português
  /// (época de Setembro a Maio; Domingos 15:00 inverno / 15:30-16:00 outono-primavera;
  /// alguns jogos ao Sábado 15:00/17:00; Taça à Quarta 20:30 ou Domingo 15:00/16:00).
  static MatchDateTimeInfo scheduleForLeagueRound({
    required int epoca,
    required int jornada,
    required int totalJornadas,
    required String homeTeamId,
  }) {
    final startYear = 2025 + epoca;
    // 2.º domingo de Setembro
    var seasonStart = DateTime(startYear, 9, 7);
    while (seasonStart.weekday != DateTime.sunday) {
      seasonStart = seasonStart.add(const Duration(days: 1));
    }
    final totalWeeks = 34; // ~Setembro até Maio
    final span = totalJornadas <= 1 ? 1 : (totalJornadas - 1);
    final weekOffset = ((jornada - 1) * totalWeeks / span).round();
    var matchDate = seasonStart.add(Duration(days: weekOffset * 7));

    final hash = homeTeamId.codeUnits.fold<int>(jornada * 31, (a, b) => a + b);
    // ~20% dos jogos passam para Sábado (clubes com iluminação ou acerto de calendário)
    final isSaturday = (hash % 5 == 0) && jornada < totalJornadas;
    if (isSaturday) {
      matchDate = matchDate.subtract(const Duration(days: 1));
    }

    final isWinter =
        matchDate.month == 11 || matchDate.month == 12 || matchDate.month == 1 || matchDate.month == 2;
    String hora;
    bool isNoite = false;
    if (isSaturday) {
      if (hash % 10 == 0) {
        hora = '19:00';
        isNoite = true;
      } else {
        hora = isWinter ? '15:00' : '17:00';
      }
    } else {
      // Domingo oficial da AF: 15:00 no inverno (horário solar), 15:30/16:00 em Set-Out e Mar-Mai
      if (isWinter) {
        hora = (hash % 3 == 0) ? '15:30' : '15:00';
      } else {
        hora = (hash % 2 == 0) ? '16:00' : '15:30';
      }
    }

    return MatchDateTimeInfo(
      diaSemana: _diasSemana[matchDate.weekday - 1],
      dataCurta: '${matchDate.day} ${_meses[matchDate.month - 1]}',
      hora: hora,
      isNoite: isNoite,
    );
  }

  static MatchDateTimeInfo scheduleForCupRound({
    required int epoca,
    required int triggerRound,
    required int totalJornadas,
    required int faseIndex,
  }) {
    final leagueInfo = scheduleForLeagueRound(
      epoca: epoca,
      jornada: triggerRound,
      totalJornadas: totalJornadas,
      homeTeamId: 'cup_$faseIndex',
    );
    // Reconstroi data aproximada e coloca a Taça na Quarta anterior (20:30) ou Domingo 16:00 na Final
    final startYear = 2025 + epoca;
    var seasonStart = DateTime(startYear, 9, 7);
    while (seasonStart.weekday != DateTime.sunday) {
      seasonStart = seasonStart.add(const Duration(days: 1));
    }
    final span = totalJornadas <= 1 ? 1 : (totalJornadas - 1);
    final weekOffset = ((triggerRound - 1) * 34 / span).round();
    var date = seasonStart.add(Duration(days: weekOffset * 7));

    if (faseIndex >= 5) {
      // Final da Taça Distrital: Domingo à tarde em campo neutro
      return MatchDateTimeInfo(
        diaSemana: 'Dom',
        dataCurta: '${date.day} ${_meses[date.month - 1]}',
        hora: '16:00',
        isNoite: false,
      );
    }
    // Eliminatórias intermédias: Quarta-feira à noite (20:30) ou Domingo 15:00
    if (faseIndex % 2 == 0) {
      date = date.subtract(const Duration(days: 4)); // Quarta-feira
      return MatchDateTimeInfo(
        diaSemana: 'Qua',
        dataCurta: '${date.day} ${_meses[date.month - 1]}',
        hora: '20:30',
        isNoite: true,
      );
    }
    return MatchDateTimeInfo(
      diaSemana: leagueInfo.diaSemana,
      dataCurta: '${date.day} ${_meses[date.month - 1]}',
      hora: '15:00',
      isNoite: false,
    );
  }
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
