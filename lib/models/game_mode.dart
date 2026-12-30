enum GameMode {
  treinador,
  jogador;

  String get label => this == GameMode.treinador ? 'Treinador' : 'Jogador';

  String get subtitle => this == GameMode.treinador
      ? 'Mini FM Distrital — Geres plantel, tática, finanças e decisões do clube.'
      : 'Estilo NSS — Crias o teu jogador, geres carreira, energia e brilhas em campo.';
}

enum PlayerPosition {
  gr,
  def,
  med,
  ava;

  String get label {
    switch (this) {
      case PlayerPosition.gr:
        return 'Guarda-Redes';
      case PlayerPosition.def:
        return 'Defesa';
      case PlayerPosition.med:
        return 'Médio';
      case PlayerPosition.ava:
        return 'Avançado';
    }
  }

  String get shortLabel {
    switch (this) {
      case PlayerPosition.gr:
        return 'GR';
      case PlayerPosition.def:
        return 'DEF';
      case PlayerPosition.med:
        return 'MED';
      case PlayerPosition.ava:
        return 'AVA';
    }
  }
}

enum PitchType {
  relvaNatural,
  relvaEncharcada,
  sintetico,
  sinteticoGasto,
  pelado,
  peladoLama;

  static PitchType parseSafe(String? raw) {
    if (raw == null) return PitchType.sintetico;
    for (final v in PitchType.values) {
      if (v.name == raw) return v;
    }
    return PitchType.sintetico;
  }

  String get label {
    switch (this) {
      case PitchType.relvaNatural:
        return 'Relva Boa';
      case PitchType.relvaEncharcada:
        return 'Relva Encharcada';
      case PitchType.sintetico:
        return 'Sintético';
      case PitchType.sinteticoGasto:
        return 'Sintético Gasto';
      case PitchType.pelado:
        return 'Pelado';
      case PitchType.peladoLama:
        return 'Pelado com Lama';
    }
  }

  bool get isPelado => this == PitchType.pelado || this == PitchType.peladoLama;

  bool get isEncharcado =>
      this == PitchType.relvaEncharcada || this == PitchType.peladoLama;

  double get speedMultiplier {
    switch (this) {
      case PitchType.relvaNatural:
        return 1.0;
      case PitchType.relvaEncharcada:
        return 0.80;
      case PitchType.sintetico:
        return 1.06;
      case PitchType.sinteticoGasto:
        return 0.96;
      case PitchType.pelado:
        return 0.90;
      case PitchType.peladoLama:
        return 0.76;
    }
  }

  /// Multiplicador de risco de lesão durante o jogo
  double get injuryMultiplier {
    switch (this) {
      case PitchType.relvaNatural:
        return 1.0;
      case PitchType.relvaEncharcada:
        return 1.25;
      case PitchType.sintetico:
        return 1.05;
      case PitchType.sinteticoGasto:
        return 1.30;
      case PitchType.pelado:
        return 1.55;
      case PitchType.peladoLama:
        return 1.75;
    }
  }

  /// Micro-variação irregular do ressalto da bola nos minijogos (pelado/lama)
  double get bounceJitter {
    switch (this) {
      case PitchType.pelado:
        return 0.032;
      case PitchType.peladoLama:
        return 0.040;
      case PitchType.sinteticoGasto:
        return 0.015;
      case PitchType.relvaEncharcada:
        return 0.010;
      case PitchType.sintetico:
        return 0.004;
      case PitchType.relvaNatural:
        return 0.0;
    }
  }

  /// Atrito nos passes rasteiros (< 1.0 trava a bola na relva encharcada/lama)
  double get passFriction {
    switch (this) {
      case PitchType.relvaEncharcada:
        return 0.82;
      case PitchType.peladoLama:
        return 0.84;
      case PitchType.pelado:
        return 0.92;
      case PitchType.sinteticoGasto:
        return 0.96;
      case PitchType.sintetico:
        return 1.04;
      case PitchType.relvaNatural:
        return 1.0;
    }
  }
}

enum TacticStyle {
  defensiva,
  equilibrada,
  ofensiva;

  String get label {
    switch (this) {
      case TacticStyle.defensiva:
        return 'Defensiva';
      case TacticStyle.equilibrada:
        return 'Equilibrada';
      case TacticStyle.ofensiva:
        return 'Ofensiva';
    }
  }
}

enum Formation {
  f442,
  f433,
  f352,
  f4231,
  f532;

  String get label {
    switch (this) {
      case Formation.f442:
        return '4-4-2';
      case Formation.f433:
        return '4-3-3';
      case Formation.f352:
        return '3-5-2';
      case Formation.f4231:
        return '4-2-3-1';
      case Formation.f532:
        return '5-3-2';
    }
  }

  /// 11 posições normalizadas (x: 0..1 esq->dir, y: 0..1 ataque->baliza própria)
  /// ordenadas do GR (índice 0) até aos avançados.
  List<(double, double)> get defaultSlots {
    switch (this) {
      case Formation.f442:
        return const [
          (0.50, 0.90), // GR
          (0.16, 0.72), (0.38, 0.75), (0.62, 0.75), (0.84, 0.72), // 4 DEF
          (0.16, 0.46), (0.39, 0.50), (0.61, 0.50), (0.84, 0.46), // 4 MED
          (0.36, 0.18), (0.64, 0.18), // 2 AVA
        ];
      case Formation.f433:
        return const [
          (0.50, 0.90), // GR
          (0.16, 0.72), (0.38, 0.75), (0.62, 0.75), (0.84, 0.72), // 4 DEF
          (0.26, 0.48), (0.50, 0.54), (0.74, 0.48), // 3 MED
          (0.18, 0.22), (0.50, 0.15), (0.82, 0.22), // 3 AVA
        ];
      case Formation.f352:
        return const [
          (0.50, 0.90), // GR
          (0.24, 0.75), (0.50, 0.77), (0.76, 0.75), // 3 DEF
          (0.12, 0.50), (0.33, 0.54), (0.50, 0.44), (0.67, 0.54), (0.88, 0.50), // 5 MED
          (0.36, 0.18), (0.64, 0.18), // 2 AVA
        ];
      case Formation.f4231:
        return const [
          (0.50, 0.90), // GR
          (0.16, 0.73), (0.38, 0.76), (0.62, 0.76), (0.84, 0.73), // 4 DEF
          (0.36, 0.56), (0.64, 0.56), // 2 Trincos
          (0.18, 0.34), (0.50, 0.36), (0.82, 0.34), // 3 Médios ofensivos
          (0.50, 0.15), // 1 Ponta de lança
        ];
      case Formation.f532:
        return const [
          (0.50, 0.90), // GR
          (0.12, 0.68), (0.31, 0.76), (0.50, 0.78), (0.69, 0.76), (0.88, 0.68), // 5 DEF
          (0.26, 0.48), (0.50, 0.52), (0.74, 0.48), // 3 MED
          (0.36, 0.18), (0.64, 0.18), // 2 AVA
        ];
    }
  }
}

enum TrainingIntensity {
  ligeiro,
  equilibrado,
  intenso;

  String get label {
    switch (this) {
      case TrainingIntensity.ligeiro:
        return 'Ligeiro (Recuperação)';
      case TrainingIntensity.equilibrado:
        return 'Equilibrado (Tático)';
      case TrainingIntensity.intenso:
        return 'Intenso (Físico)';
    }
  }

  String get description {
    switch (this) {
      case TrainingIntensity.ligeiro:
        return '+18 Energia, +3 Moral, risco de lesão quase nulo.';
      case TrainingIntensity.equilibrado:
        return '+1 a +2 Atributos/Forma, -8 Energia, risco baixo de lesão (5%).';
      case TrainingIntensity.intenso:
        return '+3 a +4 Atributos/Forma, -18 Energia, risco elevado de lesão (22%).';
    }
  }
}
