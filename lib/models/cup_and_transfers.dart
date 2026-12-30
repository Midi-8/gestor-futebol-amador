import 'player.dart';

class CupRoundState {
  static const int totalFases = 6;

  final int faseIndex; // 0 = 1.ª Elim., 1 = 2.ª Elim., 2 = Oitavos, 3 = Quartos, 4 = Meias, 5 = Final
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

  bool get isFinal => faseIndex >= totalFases - 1;

  String get faseNome {
    switch (faseIndex) {
      case 0:
        return '1.ª Eliminatória';
      case 1:
        return '2.ª Eliminatória';
      case 2:
        return 'Oitavos de Final';
      case 3:
        return 'Quartos de Final';
      case 4:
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

class ManagerJobOffer {
  final String toTeamId;
  final String toTeamName;
  final String divisaoId;
  final String divisaoNome;
  final String serieId;
  final String serieNome;
  final int orcamentoInicial;

  const ManagerJobOffer({
    required this.toTeamId,
    required this.toTeamName,
    required this.divisaoId,
    required this.divisaoNome,
    required this.serieId,
    required this.serieNome,
    required this.orcamentoInicial,
  });

  Map<String, dynamic> toJson() => {
        'toTeamId': toTeamId,
        'toTeamName': toTeamName,
        'divisaoId': divisaoId,
        'divisaoNome': divisaoNome,
        'serieId': serieId,
        'serieNome': serieNome,
        'orcamentoInicial': orcamentoInicial,
      };

  factory ManagerJobOffer.fromJson(Map<String, dynamic> json) =>
      ManagerJobOffer(
        toTeamId: json['toTeamId'] as String,
        toTeamName: json['toTeamName'] as String,
        divisaoId: json['divisaoId'] as String,
        divisaoNome: json['divisaoNome'] as String,
        serieId: json['serieId'] as String? ?? '',
        serieNome: json['serieNome'] as String? ?? 'Única',
        orcamentoInicial: json['orcamentoInicial'] as int? ?? 2200,
      );
}

class SeasonHistoryRecord {
  final int epoca;
  final String clubeNome;
  final String associacaoNome;
  final String divisao;
  final int posicaoFinal;
  final int totalEquipas;
  final int pontos;
  final int vitorias;
  final int empates;
  final int derrotas;
  final int golosMarcados;
  final int golosSofridos;
  final String desfecho;
  final int golosJogador;
  final int assistenciasJogador;
  final int jogosJogador;
  final int reputacaoFinal;

  const SeasonHistoryRecord({
    required this.epoca,
    required this.clubeNome,
    required this.associacaoNome,
    required this.divisao,
    required this.posicaoFinal,
    required this.totalEquipas,
    required this.pontos,
    required this.vitorias,
    required this.empates,
    required this.derrotas,
    required this.golosMarcados,
    required this.golosSofridos,
    required this.desfecho,
    this.golosJogador = 0,
    this.assistenciasJogador = 0,
    this.jogosJogador = 0,
    this.reputacaoFinal = 25,
  });

  Map<String, dynamic> toJson() => {
        'epoca': epoca,
        'clubeNome': clubeNome,
        'associacaoNome': associacaoNome,
        'divisao': divisao,
        'posicaoFinal': posicaoFinal,
        'totalEquipas': totalEquipas,
        'pontos': pontos,
        'vitorias': vitorias,
        'empates': empates,
        'derrotas': derrotas,
        'golosMarcados': golosMarcados,
        'golosSofridos': golosSofridos,
        'desfecho': desfecho,
        'golosJogador': golosJogador,
        'assistenciasJogador': assistenciasJogador,
        'jogosJogador': jogosJogador,
        'reputacaoFinal': reputacaoFinal,
      };

  factory SeasonHistoryRecord.fromJson(Map<String, dynamic> json) =>
      SeasonHistoryRecord(
        epoca: json['epoca'] as int? ?? 1,
        clubeNome: json['clubeNome'] as String? ?? '',
        associacaoNome: json['associacaoNome'] as String? ?? '',
        divisao: json['divisao'] as String? ?? '',
        posicaoFinal: json['posicaoFinal'] as int? ?? 1,
        totalEquipas: json['totalEquipas'] as int? ?? 16,
        pontos: json['pontos'] as int? ?? 0,
        vitorias: json['vitorias'] as int? ?? 0,
        empates: json['empates'] as int? ?? 0,
        derrotas: json['derrotas'] as int? ?? 0,
        golosMarcados: json['golosMarcados'] as int? ?? 0,
        golosSofridos: json['golosSofridos'] as int? ?? 0,
        desfecho: json['desfecho'] as String? ?? 'Concluída',
        golosJogador: json['golosJogador'] as int? ?? 0,
        assistenciasJogador: json['assistenciasJogador'] as int? ?? 0,
        jogosJogador: json['jogosJogador'] as int? ?? 0,
        reputacaoFinal: json['reputacaoFinal'] as int? ?? 25,
      );
}
