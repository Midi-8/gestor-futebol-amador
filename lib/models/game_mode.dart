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
  sintetico,
  pelado,
  peladoLama;

  String get label {
    switch (this) {
      case PitchType.relvaNatural:
        return 'Relva Natural';
      case PitchType.sintetico:
        return 'Sintético';
      case PitchType.pelado:
        return 'Pelado';
      case PitchType.peladoLama:
        return 'Pelado com Lama';
    }
  }

  double get speedMultiplier {
    switch (this) {
      case PitchType.relvaNatural:
        return 1.0;
      case PitchType.sintetico:
        return 1.08;
      case PitchType.pelado:
        return 0.92;
      case PitchType.peladoLama:
        return 0.78;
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
  f352;

  String get label {
    switch (this) {
      case Formation.f442:
        return '4-4-2';
      case Formation.f433:
        return '4-3-3';
      case Formation.f352:
        return '3-5-2';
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
