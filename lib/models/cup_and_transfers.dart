import 'player.dart';

class CupRoundState {
  final int faseIndex; // 0 = Oitavos, 1 = Quartos, 2 = Meias, 3 = Final
  final String opponentTeamId;
  final String opponentTeamName;
  final int opponentStrength;
  final bool isHome;
  final bool eliminatoriaPendente;
  final bool eliminado;
  final bool campeaoTaca;

  const CupRoundState({
    this.faseIndex = 0,
    required this.opponentTeamId,
    required this.opponentTeamName,
    required this.opponentStrength,
    this.isHome = true,
    this.eliminatoriaPendente = false,
    this.eliminado = false,
    this.campeaoTaca = false,
  });

  String get faseNome {
    switch (faseIndex) {
      case 0:
        return 'Oitavos de Final';
      case 1:
        return 'Quartos de Final';
      case 2:
        return 'Meias-Finais';
      default:
        return 'Final da Taça Distrital';
    }
  }

  CupRoundState copyWith({
    int? faseIndex,
    String? opponentTeamId,
    String? opponentTeamName,
    int? opponentStrength,
    bool? isHome,
    bool? eliminatoriaPendente,
    bool? eliminado,
    bool? campeaoTaca,
  }) {
    return CupRoundState(
      faseIndex: faseIndex ?? this.faseIndex,
      opponentTeamId: opponentTeamId ?? this.opponentTeamId,
      opponentTeamName: opponentTeamName ?? this.opponentTeamName,
      opponentStrength: opponentStrength ?? this.opponentStrength,
      isHome: isHome ?? this.isHome,
      eliminatoriaPendente: eliminatoriaPendente ?? this.eliminatoriaPendente,
      eliminado: eliminado ?? this.eliminado,
      campeaoTaca: campeaoTaca ?? this.campeaoTaca,
    );
  }

  Map<String, dynamic> toJson() => {
        'faseIndex': faseIndex,
        'opponentTeamId': opponentTeamId,
        'opponentTeamName': opponentTeamName,
        'opponentStrength': opponentStrength,
        'isHome': isHome,
        'eliminatoriaPendente': eliminatoriaPendente,
        'eliminado': eliminado,
        'campeaoTaca': campeaoTaca,
      };

  factory CupRoundState.fromJson(Map<String, dynamic> json) => CupRoundState(
        faseIndex: json['faseIndex'] as int? ?? 0,
        opponentTeamId: json['opponentTeamId'] as String? ?? '',
        opponentTeamName: json['opponentTeamName'] as String? ?? '',
        opponentStrength: json['opponentStrength'] as int? ?? 60,
        isHome: json['isHome'] as bool? ?? true,
        eliminatoriaPendente: json['eliminatoriaPendente'] as bool? ?? false,
        eliminado: json['eliminado'] as bool? ?? false,
        campeaoTaca: json['campeaoTaca'] as bool? ?? false,
      );
}

class MarketListing {
  final Player player;
  final String? fromTeamId;
  final String fromTeamName;
  final int preco;
  final bool isFreeAgent;

  const MarketListing({
    required this.player,
    this.fromTeamId,
    required this.fromTeamName,
    required this.preco,
    this.isFreeAgent = false,
  });
}

class PlayerTransferOffer {
  final String toTeamId;
  final String toTeamName;
  final String divisaoNome;
  final int premioAssinatura;
  final int salarioPorJogo;

  const PlayerTransferOffer({
    required this.toTeamId,
    required this.toTeamName,
    required this.divisaoNome,
    required this.premioAssinatura,
    required this.salarioPorJogo,
  });

  Map<String, dynamic> toJson() => {
        'toTeamId': toTeamId,
        'toTeamName': toTeamName,
        'divisaoNome': divisaoNome,
        'premioAssinatura': premioAssinatura,
        'salarioPorJogo': salarioPorJogo,
      };

  factory PlayerTransferOffer.fromJson(Map<String, dynamic> json) =>
      PlayerTransferOffer(
        toTeamId: json['toTeamId'] as String,
        toTeamName: json['toTeamName'] as String,
        divisaoNome: json['divisaoNome'] as String,
        premioAssinatura: json['premioAssinatura'] as int,
        salarioPorJogo: json['salarioPorJogo'] as int,
      );
}

class TrophyRecord {
  final int epoca;
  final String titulo;
  final String detalhe;

  const TrophyRecord({
    required this.epoca,
    required this.titulo,
    required this.detalhe,
  });

  Map<String, dynamic> toJson() => {
        'epoca': epoca,
        'titulo': titulo,
        'detalhe': detalhe,
      };

  factory TrophyRecord.fromJson(Map<String, dynamic> json) => TrophyRecord(
        epoca: json['epoca'] as int,
        titulo: json['titulo'] as String,
        detalhe: json['detalhe'] as String,
      );
}
