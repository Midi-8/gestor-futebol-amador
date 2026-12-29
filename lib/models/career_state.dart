import 'cup_and_transfers.dart';
import 'game_mode.dart';
import 'match_models.dart';
import 'player.dart';
import 'sponsor.dart';
import 'team.dart';

class CareerState {
  final GameMode mode;
  final String managerOrPlayerName;
  final String userTeamId;
  final String? userPlayerId;
  final String associacaoId;
  final String associacaoNome;
  final String divisaoId;
  final String divisao;
  final String serieId;
  final String serieNome;
  final int epoca;
  final int jornadaAtual;
  final int dinheiro;
  final int relacaoDirecao;
  final int relacaoBalneario;
  final int relacaoAdeptos;
  final int energiaPessoal;
  final int moralGeral;
  final Formation formacao;
  final TacticStyle tatica;
  final bool treinoFeitoEstaSemana;
  final bool dilemaResolvidoEstaSemana;
  final String? dilemaAtualId;
  final int bonusProximoJogo;
  final int nivelRelvado;
  final int nivelChuteiras;
  final bool jovemPromovidoEstaEpoca;
  final int precoBilhete; // 3, 5 ou 8 €
  final int dividaBanco; // saldo em dívida ao banco
  final int prestacaoJornada; // prestação fixa por jornada
  final int nivelBar; // Bar / Sede do Clube (1-3) -> receita extra em casa
  final int nivelAcademia; // Centro de Formação (1-3) -> melhores jovens
  final int nivelAgente; // Agente Desportivo (1-3, Modo Jogador)
  final List<String> bensPessoais; // 'relogio', 'carro', 'apartamento', 'cafe_vila'
  final bool premioJogoAtivo; // Prémio de jogo ao plantel para a próxima jornada
  final int reputacao;
  final String? promessaEpoca; // 'titulo', 'subida', 'manutencao'
  final List<String> efeitosAtivos; // 'streaming_local', 'caldeirao_casa', 'staff_fisico'
  final String? eventoAgendadoId;
  final int? eventoAgendadoJornada;
  final String planoPreJogo; // 'equilibrado', 'pressao_alta', 'bloco_baixo', 'jogo_duro'
  final List<String> manchetes;
  final Sponsor? patrocinador;
  final List<Team> equipas;
  final List<Fixture> calendario;
  final List<CareerLogEntry> historico;
  final CupRoundState? tacaDistrital;
  final List<TrophyRecord> trofeus;
  final List<PlayerTransferOffer> propostasTransferencia;
  final bool despedido;
  final bool epocaTerminada;

  const CareerState({
    required this.mode,
    required this.managerOrPlayerName,
    required this.userTeamId,
    this.userPlayerId,
    required this.associacaoId,
    required this.associacaoNome,
    required this.divisaoId,
    required this.divisao,
    this.serieId = '',
    this.serieNome = 'Única',
    this.epoca = 1,
    this.jornadaAtual = 1,
    required this.dinheiro,
    this.relacaoDirecao = 62,
    this.relacaoBalneario = 65,
    this.relacaoAdeptos = 58,
    this.energiaPessoal = 92,
    this.moralGeral = 68,
    this.formacao = Formation.f442,
    this.tatica = TacticStyle.equilibrada,
    this.treinoFeitoEstaSemana = false,
    this.dilemaResolvidoEstaSemana = false,
    this.dilemaAtualId,
    this.bonusProximoJogo = 0,
    this.nivelRelvado = 1,
    this.nivelChuteiras = 1,
    this.jovemPromovidoEstaEpoca = false,
    this.precoBilhete = 5,
    this.dividaBanco = 0,
    this.prestacaoJornada = 0,
    this.nivelBar = 1,
    this.nivelAcademia = 1,
    this.nivelAgente = 1,
    this.bensPessoais = const [],
    this.premioJogoAtivo = false,
    this.reputacao = 25,
    this.promessaEpoca,
    this.efeitosAtivos = const [],
    this.eventoAgendadoId,
    this.eventoAgendadoJornada,
    this.planoPreJogo = 'equilibrado',
    this.manchetes = const [],
    this.patrocinador,
    required this.equipas,
    required this.calendario,
    this.historico = const [],
    this.tacaDistrital,
    this.trofeus = const [],
    this.propostasTransferencia = const [],
    this.despedido = false,
    this.epocaTerminada = false,
  });

  Team get userTeam => equipas.firstWhere((t) => t.id == userTeamId);

  Player? get userPlayer {
    if (userPlayerId == null) return null;
    for (final p in userTeam.plantel) {
      if (p.id == userPlayerId) return p;
    }
    return null;
  }

  int get totalJornadas {
    if (calendario.isEmpty) return (equipas.length - 1) * 2;
    int maxJ = 0;
    for (final f in calendario) {
      if (f.jornada > maxJ) maxJ = f.jornada;
    }
    return maxJ;
  }

  String get competicaoLabel =>
      serieNome.isNotEmpty && serieNome != 'Única'
          ? '$divisao • $serieNome'
          : divisao;

  List<Team> get tabelaClassificativa {
    final sorted = List<Team>.from(equipas);
    sorted.sort((a, b) {
      final pts = b.pontos.compareTo(a.pontos);
      if (pts != 0) return pts;
      final diff = b.diferencaGolos.compareTo(a.diferencaGolos);
      if (diff != 0) return diff;
      final gm = b.golosMarcados.compareTo(a.golosMarcados);
      if (gm != 0) return gm;
      return a.nome.compareTo(b.nome);
    });
    return sorted;
  }

  int get posicaoAtual =>
      tabelaClassificativa.indexWhere((t) => t.id == userTeamId) + 1;

  Fixture? get proximoJogoUsuario {
    for (final f in calendario) {
      if (f.jornada == jornadaAtual &&
          !f.played &&
          (f.homeTeamId == userTeamId || f.awayTeamId == userTeamId)) {
        return f;
      }
    }
    return null;
  }

  Team teamById(String id) => equipas.firstWhere((t) => t.id == id);

  CareerState copyWith({
    GameMode? mode,
    String? managerOrPlayerName,
    String? userTeamId,
    String? userPlayerId,
    String? associacaoId,
    String? associacaoNome,
    String? divisaoId,
    String? divisao,
    String? serieId,
    String? serieNome,
    int? epoca,
    int? jornadaAtual,
    int? dinheiro,
    int? relacaoDirecao,
    int? relacaoBalneario,
    int? relacaoAdeptos,
    int? energiaPessoal,
    int? moralGeral,
    Formation? formacao,
    TacticStyle? tatica,
    bool? treinoFeitoEstaSemana,
    bool? dilemaResolvidoEstaSemana,
    String? dilemaAtualId,
    bool clearDilemaAtual = false,
    int? bonusProximoJogo,
    int? nivelRelvado,
    int? nivelChuteiras,
    bool? jovemPromovidoEstaEpoca,
    int? precoBilhete,
    int? dividaBanco,
    int? prestacaoJornada,
    int? nivelBar,
    int? nivelAcademia,
    int? nivelAgente,
    List<String>? bensPessoais,
    bool? premioJogoAtivo,
    int? reputacao,
    String? promessaEpoca,
    bool clearPromessaEpoca = false,
    List<String>? efeitosAtivos,
    String? eventoAgendadoId,
    int? eventoAgendadoJornada,
    bool clearEventoAgendado = false,
    String? planoPreJogo,
    List<String>? manchetes,
    Sponsor? patrocinador,
    List<Team>? equipas,
    List<Fixture>? calendario,
    List<CareerLogEntry>? historico,
    CupRoundState? tacaDistrital,
    List<TrophyRecord>? trofeus,
    List<PlayerTransferOffer>? propostasTransferencia,
    bool? despedido,
    bool? epocaTerminada,
  }) {
    return CareerState(
      mode: mode ?? this.mode,
      managerOrPlayerName: managerOrPlayerName ?? this.managerOrPlayerName,
      userTeamId: userTeamId ?? this.userTeamId,
      userPlayerId: userPlayerId ?? this.userPlayerId,
      associacaoId: associacaoId ?? this.associacaoId,
      associacaoNome: associacaoNome ?? this.associacaoNome,
      divisaoId: divisaoId ?? this.divisaoId,
      divisao: divisao ?? this.divisao,
      serieId: serieId ?? this.serieId,
      serieNome: serieNome ?? this.serieNome,
      epoca: epoca ?? this.epoca,
      jornadaAtual: jornadaAtual ?? this.jornadaAtual,
      dinheiro: dinheiro ?? this.dinheiro,
      relacaoDirecao: (relacaoDirecao ?? this.relacaoDirecao).clamp(0, 100),
      relacaoBalneario: (relacaoBalneario ?? this.relacaoBalneario).clamp(0, 100),
      relacaoAdeptos: (relacaoAdeptos ?? this.relacaoAdeptos).clamp(0, 100),
      energiaPessoal: (energiaPessoal ?? this.energiaPessoal).clamp(0, 100),
      moralGeral: (moralGeral ?? this.moralGeral).clamp(0, 100),
      formacao: formacao ?? this.formacao,
      tatica: tatica ?? this.tatica,
      treinoFeitoEstaSemana:
          treinoFeitoEstaSemana ?? this.treinoFeitoEstaSemana,
      dilemaResolvidoEstaSemana:
          dilemaResolvidoEstaSemana ?? this.dilemaResolvidoEstaSemana,
      dilemaAtualId:
          clearDilemaAtual ? null : (dilemaAtualId ?? this.dilemaAtualId),
      bonusProximoJogo: (bonusProximoJogo ?? this.bonusProximoJogo).clamp(-12, 12),
      nivelRelvado: (nivelRelvado ?? this.nivelRelvado).clamp(1, 3),
      nivelChuteiras: (nivelChuteiras ?? this.nivelChuteiras).clamp(1, 3),
      jovemPromovidoEstaEpoca:
          jovemPromovidoEstaEpoca ?? this.jovemPromovidoEstaEpoca,
      precoBilhete: precoBilhete ?? this.precoBilhete,
      dividaBanco: (dividaBanco ?? this.dividaBanco).clamp(0, 99999),
      prestacaoJornada:
          (prestacaoJornada ?? this.prestacaoJornada).clamp(0, 9999),
      nivelBar: (nivelBar ?? this.nivelBar).clamp(1, 3),
      nivelAcademia: (nivelAcademia ?? this.nivelAcademia).clamp(1, 3),
      nivelAgente: (nivelAgente ?? this.nivelAgente).clamp(1, 3),
      bensPessoais: bensPessoais ?? this.bensPessoais,
      premioJogoAtivo: premioJogoAtivo ?? this.premioJogoAtivo,
      reputacao: (reputacao ?? this.reputacao).clamp(0, 100),
      promessaEpoca:
          clearPromessaEpoca ? null : (promessaEpoca ?? this.promessaEpoca),
      efeitosAtivos: efeitosAtivos ?? this.efeitosAtivos,
      eventoAgendadoId: clearEventoAgendado
          ? null
          : (eventoAgendadoId ?? this.eventoAgendadoId),
      eventoAgendadoJornada: clearEventoAgendado
          ? null
          : (eventoAgendadoJornada ?? this.eventoAgendadoJornada),
      planoPreJogo: planoPreJogo ?? this.planoPreJogo,
      manchetes: manchetes ?? this.manchetes,
      patrocinador: patrocinador ?? this.patrocinador,
      equipas: equipas ?? this.equipas,
      calendario: calendario ?? this.calendario,
      historico: historico ?? this.historico,
      tacaDistrital: tacaDistrital ?? this.tacaDistrital,
      trofeus: trofeus ?? this.trofeus,
      propostasTransferencia:
          propostasTransferencia ?? this.propostasTransferencia,
      despedido: despedido ?? this.despedido,
      epocaTerminada: epocaTerminada ?? this.epocaTerminada,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'managerOrPlayerName': managerOrPlayerName,
        'userTeamId': userTeamId,
        'userPlayerId': userPlayerId,
        'associacaoId': associacaoId,
        'associacaoNome': associacaoNome,
        'divisaoId': divisaoId,
        'divisao': divisao,
        'serieId': serieId,
        'serieNome': serieNome,
        'epoca': epoca,
        'jornadaAtual': jornadaAtual,
        'dinheiro': dinheiro,
        'relacaoDirecao': relacaoDirecao,
        'relacaoBalneario': relacaoBalneario,
        'relacaoAdeptos': relacaoAdeptos,
        'energiaPessoal': energiaPessoal,
        'moralGeral': moralGeral,
        'formacao': formacao.name,
        'tatica': tatica.name,
        'treinoFeitoEstaSemana': treinoFeitoEstaSemana,
        'dilemaResolvidoEstaSemana': dilemaResolvidoEstaSemana,
        'dilemaAtualId': dilemaAtualId,
        'bonusProximoJogo': bonusProximoJogo,
        'nivelRelvado': nivelRelvado,
        'nivelChuteiras': nivelChuteiras,
        'jovemPromovidoEstaEpoca': jovemPromovidoEstaEpoca,
        'precoBilhete': precoBilhete,
        'dividaBanco': dividaBanco,
        'prestacaoJornada': prestacaoJornada,
        'nivelBar': nivelBar,
        'nivelAcademia': nivelAcademia,
        'nivelAgente': nivelAgente,
        'bensPessoais': bensPessoais,
        'premioJogoAtivo': premioJogoAtivo,
        'reputacao': reputacao,
        'promessaEpoca': promessaEpoca,
        'efeitosAtivos': efeitosAtivos,
        'eventoAgendadoId': eventoAgendadoId,
        'eventoAgendadoJornada': eventoAgendadoJornada,
        'planoPreJogo': planoPreJogo,
        'manchetes': manchetes,
        'patrocinador': patrocinador?.toJson(),
        'equipas': equipas.map((e) => e.toJson()).toList(),
        'calendario': calendario.map((f) => f.toJson()).toList(),
        'historico': historico.map((h) => h.toJson()).toList(),
        'tacaDistrital': tacaDistrital?.toJson(),
        'trofeus': trofeus.map((t) => t.toJson()).toList(),
        'propostasTransferencia':
            propostasTransferencia.map((p) => p.toJson()).toList(),
        'despedido': despedido,
        'epocaTerminada': epocaTerminada,
      };

  factory CareerState.fromJson(Map<String, dynamic> json) => CareerState(
        mode: GameMode.values.byName(json['mode'] as String),
        managerOrPlayerName: json['managerOrPlayerName'] as String,
        userTeamId: json['userTeamId'] as String,
        userPlayerId: json['userPlayerId'] as String?,
        associacaoId: json['associacaoId'] as String? ?? 'af_porto',
        associacaoNome: json['associacaoNome'] as String? ?? 'AF Porto',
        divisaoId: json['divisaoId'] as String? ?? 'af_porto_ligapro',
        divisao: json['divisao'] as String,
        serieId: json['serieId'] as String? ?? '',
        serieNome: json['serieNome'] as String? ?? 'Única',
        epoca: json['epoca'] as int? ?? 1,
        jornadaAtual: json['jornadaAtual'] as int? ?? 1,
        dinheiro: json['dinheiro'] as int? ?? 0,
        relacaoDirecao: json['relacaoDirecao'] as int? ?? 60,
        relacaoBalneario: json['relacaoBalneario'] as int? ?? 60,
        relacaoAdeptos: json['relacaoAdeptos'] as int? ?? 60,
        energiaPessoal: json['energiaPessoal'] as int? ?? 90,
        moralGeral: json['moralGeral'] as int? ?? 65,
        formacao: Formation.values.byName(json['formacao'] as String? ?? 'f442'),
        tatica: TacticStyle.values
            .byName(json['tatica'] as String? ?? 'equilibrada'),
        treinoFeitoEstaSemana: json['treinoFeitoEstaSemana'] as bool? ?? false,
        dilemaResolvidoEstaSemana:
            json['dilemaResolvidoEstaSemana'] as bool? ?? false,
        dilemaAtualId: json['dilemaAtualId'] as String?,
        bonusProximoJogo: json['bonusProximoJogo'] as int? ?? 0,
        nivelRelvado: json['nivelRelvado'] as int? ?? 1,
        nivelChuteiras: json['nivelChuteiras'] as int? ?? 1,
        jovemPromovidoEstaEpoca:
            json['jovemPromovidoEstaEpoca'] as bool? ?? false,
        precoBilhete: json['precoBilhete'] as int? ?? 5,
        dividaBanco: json['dividaBanco'] as int? ?? 0,
        prestacaoJornada: json['prestacaoJornada'] as int? ?? 0,
        nivelBar: json['nivelBar'] as int? ?? 1,
        nivelAcademia: json['nivelAcademia'] as int? ?? 1,
        nivelAgente: json['nivelAgente'] as int? ?? 1,
        bensPessoais: (json['bensPessoais'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        premioJogoAtivo: json['premioJogoAtivo'] as bool? ?? false,
        reputacao: json['reputacao'] as int? ?? 25,
        promessaEpoca: json['promessaEpoca'] as String?,
        efeitosAtivos: (json['efeitosAtivos'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        eventoAgendadoId: json['eventoAgendadoId'] as String?,
        eventoAgendadoJornada: json['eventoAgendadoJornada'] as int?,
        planoPreJogo: json['planoPreJogo'] as String? ?? 'equilibrado',
        manchetes: (json['manchetes'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        patrocinador: json['patrocinador'] != null
            ? Sponsor.fromJson(json['patrocinador'] as Map<String, dynamic>)
            : null,
        equipas: (json['equipas'] as List<dynamic>)
            .map((e) => Team.fromJson(e as Map<String, dynamic>))
            .toList(),
        calendario: (json['calendario'] as List<dynamic>)
            .map((f) => Fixture.fromJson(f as Map<String, dynamic>))
            .toList(),
        historico: (json['historico'] as List<dynamic>? ?? [])
            .map((h) => CareerLogEntry.fromJson(h as Map<String, dynamic>))
            .toList(),
        tacaDistrital: json['tacaDistrital'] != null
            ? CupRoundState.fromJson(
                json['tacaDistrital'] as Map<String, dynamic>)
            : null,
        trofeus: (json['trofeus'] as List<dynamic>? ?? [])
            .map((t) => TrophyRecord.fromJson(t as Map<String, dynamic>))
            .toList(),
        propostasTransferencia:
            (json['propostasTransferencia'] as List<dynamic>? ?? [])
                .map((p) =>
                    PlayerTransferOffer.fromJson(p as Map<String, dynamic>))
                .toList(),
        despedido: json['despedido'] as bool? ?? false,
        epocaTerminada: json['epocaTerminada'] as bool? ?? false,
      );
}
