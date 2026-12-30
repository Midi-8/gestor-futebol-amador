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
  final int dinheiroTrabalho; // Conta Trabalho / Vida Pessoal separada do Futebol (Modo Jogador)
  final int relacaoDirecao;
  final int relacaoBalneario;
  final int relacaoAdeptos;
  final int energiaPessoal;
  final int moralGeral;
  final Formation formacao;
  final TacticStyle tatica;
  final Map<String, List<double>> posicoesTaticas; // playerId -> [x, y] (0..1)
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
  final List<String> formaRecente; // últimas 5: 'V', 'E', 'D'
  final int nivelDisciplina; // 0..100 (baixo = Carismático, alto = General)
  final int nivelLealdade; // 0..100 (baixo = Ambicioso, alto = Fiel ao Clube)
  final int relacaoVidaPessoal; // 0..100 (Família / Vida Pessoal — Modo Jogador)
  final String empregoAtual; // 'sem_emprego', 'cafe_parttime', 'armazem', 'personal_online'
  final List<String> habilidadesJogador; // 'pe_canhao', 'mestre_curva', 'sangue_frio', 'pulmao_aco'
  final String? capitaoId; // Capitão de equipa (Modo Treinador)
  final String? rivalId; // Rival direto na série (Clássico Distrital)
  final String? relatorioAdversario; // Relatório de espionagem da semana
  final bool espiouEstaSemana;
  final int ultimaReuniaoJornada;
  final String? promessaEpoca; // 'titulo', 'subida', 'manutencao'
  final List<String> efeitosAtivos; // 'streaming_local', 'caldeirao_casa', 'staff_fisico'
  final String? eventoAgendadoId;
  final int? eventoAgendadoJornada;
  final Map<String, int> dilemasRecentes; // dilemmaId -> época em que ocorreu
  final String planoPreJogo; // 'equilibrado', 'pressao_alta', 'bloco_baixo', 'jogo_duro'
  final String declaracaoPreJogo; // 'humilde', 'confiante', 'provocar', 'blindar'
  final bool acaoSemanaFeita;
  final List<String> manchetes;
  final Sponsor? patrocinador;
  final List<Team> equipas;
  final List<Fixture> calendario;
  final List<CareerLogEntry> historico;
  final List<SeasonHistoryRecord> historicoEpocas;
  final List<int> historicoPosicoes; // Posição na tabela em cada jornada da época
  final List<String> conquistasDesbloqueadas;
  final String? pedidoJogadorId; // ID do jogador com pedido ativo no balneário
  final String? pedidoJogadorTexto;
  final String? alertaVidaAmadora; // Aviso semanal de trabalho/fadiga no plantel (Treinador)
  final String? bichoPrometido; // 'dinheiro' | 'jantar' | null ("O Bicho" para dérbi/taça)
  final bool tacaPortugalPendente;
  final String? tacaPortugalAdversario;
  final int tacaPortugalForca;
  final int carreiraJogos;
  final int carreiraVitorias;
  final int carreiraEmpates;
  final int carreiraDerrotas;
  final int carreiraGolosJogador;
  final int carreiraAssistenciasJogador;
  final int carreiraCortesJogador;
  final CupRoundState? tacaDistrital;
  final List<TrophyRecord> trofeus;
  final List<PlayerTransferOffer> propostasTransferencia;
  final List<ManagerJobOffer> propostasTreinador;
  final bool despedido;
  final bool epocaTerminada;
  final bool reformadoComoJogador;
  // Expansão Completa (Estádio, Staff, Química, Pré-Época, Taça das Regiões, Recordes & Desafios)
  final String nomeEstadio;
  final int nivelBancada; // 1..3
  final String? staffContratado; // 'adjunto' | 'fisico' | 'gr' | null
  final String? parceiroAtaqueId; // Modo Jogador: colega com química
  final int quimicaOnze; // 0..100
  final bool preEpocaFeita;
  final bool tacaRegioesPendente;
  final String? tacaRegioesAdversario;
  final int recordeMaiorGoleadaDiff;
  final String? recordeMaiorGoleadaTexto;
  final int recordeSerieInvicta;
  final int serieInvictaAtual;
  final double recordeMelhorNota;
  final String? desafioAtivoId;
  final String? desafioTitulo;
  final String? desafioObjetivo;
  final bool desafioConcluido;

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
    this.dinheiroTrabalho = 250,
    this.relacaoDirecao = 62,
    this.relacaoBalneario = 65,
    this.relacaoAdeptos = 58,
    this.energiaPessoal = 92,
    this.moralGeral = 68,
    this.formacao = Formation.f442,
    this.tatica = TacticStyle.equilibrada,
    this.posicoesTaticas = const {},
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
    this.formaRecente = const [],
    this.nivelDisciplina = 50,
    this.nivelLealdade = 55,
    this.relacaoVidaPessoal = 72,
    this.empregoAtual = 'cafe_parttime',
    this.habilidadesJogador = const [],
    this.capitaoId,
    this.rivalId,
    this.relatorioAdversario,
    this.espiouEstaSemana = false,
    this.ultimaReuniaoJornada = -5,
    this.promessaEpoca,
    this.efeitosAtivos = const [],
    this.eventoAgendadoId,
    this.eventoAgendadoJornada,
    this.dilemasRecentes = const {},
    this.planoPreJogo = 'equilibrado',
    this.declaracaoPreJogo = 'humilde',
    this.acaoSemanaFeita = false,
    this.manchetes = const [],
    this.patrocinador,
    required this.equipas,
    required this.calendario,
    this.historico = const [],
    this.historicoEpocas = const [],
    this.historicoPosicoes = const [],
    this.conquistasDesbloqueadas = const [],
    this.pedidoJogadorId,
    this.pedidoJogadorTexto,
    this.alertaVidaAmadora,
    this.bichoPrometido,
    this.tacaPortugalPendente = false,
    this.tacaPortugalAdversario,
    this.tacaPortugalForca = 78,
    this.carreiraJogos = 0,
    this.carreiraVitorias = 0,
    this.carreiraEmpates = 0,
    this.carreiraDerrotas = 0,
    this.carreiraGolosJogador = 0,
    this.carreiraAssistenciasJogador = 0,
    this.carreiraCortesJogador = 0,
    this.tacaDistrital,
    this.trofeus = const [],
    this.propostasTransferencia = const [],
    this.propostasTreinador = const [],
    this.despedido = false,
    this.epocaTerminada = false,
    this.reformadoComoJogador = false,
    this.nomeEstadio = '',
    this.nivelBancada = 1,
    this.staffContratado,
    this.parceiroAtaqueId,
    this.quimicaOnze = 55,
    this.preEpocaFeita = false,
    this.tacaRegioesPendente = false,
    this.tacaRegioesAdversario,
    this.recordeMaiorGoleadaDiff = 0,
    this.recordeMaiorGoleadaTexto,
    this.recordeSerieInvicta = 0,
    this.serieInvictaAtual = 0,
    this.recordeMelhorNota = 0.0,
    this.desafioAtivoId,
    this.desafioTitulo,
    this.desafioObjetivo,
    this.desafioConcluido = false,
  });

  String get nomeEstadioEfetivo =>
      nomeEstadio.trim().isNotEmpty ? nomeEstadio : 'Parque de Jogos ${userTeam.nome}';

  bool get podeAssumirBanco =>
      mode == GameMode.jogador && (userPlayer?.idade ?? 0) >= 35;

  bool get janelaReformaObrigatoria =>
      mode == GameMode.jogador && (userPlayer?.idade ?? 0) >= 38;

  Team get userTeam => equipas.firstWhere((t) => t.id == userTeamId);

  bool get emChamas =>
      formaRecente.length >= 3 &&
      formaRecente.take(3).every((r) => r == 'V');

  bool get emCrise =>
      formaRecente.length >= 3 &&
      formaRecente.take(3).every((r) => r == 'D');

  String get alcunhaDistrital {
    if (reputacao >= 80 && nivelLealdade >= 65) return 'Lenda da Vila';
    if (reputacao >= 75) return 'Fenómeno da Distrital';
    if (mode == GameMode.treinador) {
      if (nivelDisciplina >= 68) return 'O General do Pelado';
      if (nivelDisciplina <= 36) return 'Paizão do Balneário';
      if (nivelLealdade <= 35) return 'Caçador de Projetos';
      if (emChamas) return 'O Imparável';
      return 'Estratega Distrital';
    } else {
      if (habilidadesJogador.length >= 3) return 'Mágico de Domingo';
      if (nivelLealdade >= 72) return 'Prata da Casa';
      if (nivelLealdade <= 35) return 'Estrela em Fuga';
      if (emChamas) return 'Pé Quente';
      return 'Jovem Promessa';
    }
  }

  String get estatutoJogador {
    final p = userPlayer;
    if (p == null) return 'Titular';
    final impact = p.golos + p.assistencias + (reputacao ~/ 10);
    if (impact >= 20 || reputacao >= 75) return 'Lenda do Clube';
    if (impact >= 11 || reputacao >= 52) return 'Estrela da Equipa';
    if (p.jogos >= 4) return 'Titular Indiscutível';
    return 'Promessa em Ascensão';
  }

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

  Team teamById(String id) => equipas.firstWhere(
        (t) => t.id == id,
        orElse: () => equipas.first,
      );

  CareerState copyWith({
    GameMode? mode,
    String? managerOrPlayerName,
    String? userTeamId,
    String? userPlayerId,
    bool clearUserPlayerId = false,
    String? associacaoId,
    String? associacaoNome,
    String? divisaoId,
    String? divisao,
    String? serieId,
    String? serieNome,
    int? epoca,
    int? jornadaAtual,
    int? dinheiro,
    int? dinheiroTrabalho,
    int? relacaoDirecao,
    int? relacaoBalneario,
    int? relacaoAdeptos,
    int? energiaPessoal,
    int? moralGeral,
    Formation? formacao,
    TacticStyle? tatica,
    Map<String, List<double>>? posicoesTaticas,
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
    List<String>? formaRecente,
    int? nivelDisciplina,
    int? nivelLealdade,
    int? relacaoVidaPessoal,
    String? empregoAtual,
    List<String>? habilidadesJogador,
    String? capitaoId,
    String? rivalId,
    String? relatorioAdversario,
    bool clearRelatorioAdversario = false,
    bool? espiouEstaSemana,
    int? ultimaReuniaoJornada,
    String? promessaEpoca,
    bool clearPromessaEpoca = false,
    List<String>? efeitosAtivos,
    String? eventoAgendadoId,
    int? eventoAgendadoJornada,
    bool clearEventoAgendado = false,
    Map<String, int>? dilemasRecentes,
    String? planoPreJogo,
    String? declaracaoPreJogo,
    bool? acaoSemanaFeita,
    List<String>? manchetes,
    Sponsor? patrocinador,
    List<Team>? equipas,
    List<Fixture>? calendario,
    List<CareerLogEntry>? historico,
    List<SeasonHistoryRecord>? historicoEpocas,
    List<int>? historicoPosicoes,
    List<String>? conquistasDesbloqueadas,
    String? pedidoJogadorId,
    String? pedidoJogadorTexto,
    bool clearPedidoJogador = false,
    String? alertaVidaAmadora,
    bool clearAlertaVidaAmadora = false,
    String? bichoPrometido,
    bool clearBichoPrometido = false,
    bool? tacaPortugalPendente,
    String? tacaPortugalAdversario,
    int? tacaPortugalForca,
    int? carreiraJogos,
    int? carreiraVitorias,
    int? carreiraEmpates,
    int? carreiraDerrotas,
    int? carreiraGolosJogador,
    int? carreiraAssistenciasJogador,
    int? carreiraCortesJogador,
    CupRoundState? tacaDistrital,
    List<TrophyRecord>? trofeus,
    List<PlayerTransferOffer>? propostasTransferencia,
    List<ManagerJobOffer>? propostasTreinador,
    bool? despedido,
    bool? epocaTerminada,
    bool? reformadoComoJogador,
    String? nomeEstadio,
    int? nivelBancada,
    String? staffContratado,
    bool clearStaffContratado = false,
    String? parceiroAtaqueId,
    int? quimicaOnze,
    bool? preEpocaFeita,
    bool? tacaRegioesPendente,
    String? tacaRegioesAdversario,
    int? recordeMaiorGoleadaDiff,
    String? recordeMaiorGoleadaTexto,
    int? recordeSerieInvicta,
    int? serieInvictaAtual,
    double? recordeMelhorNota,
    String? desafioAtivoId,
    String? desafioTitulo,
    String? desafioObjetivo,
    bool? desafioConcluido,
  }) {
    return CareerState(
      mode: mode ?? this.mode,
      managerOrPlayerName: managerOrPlayerName ?? this.managerOrPlayerName,
      userTeamId: userTeamId ?? this.userTeamId,
      userPlayerId:
          clearUserPlayerId ? null : (userPlayerId ?? this.userPlayerId),
      associacaoId: associacaoId ?? this.associacaoId,
      associacaoNome: associacaoNome ?? this.associacaoNome,
      divisaoId: divisaoId ?? this.divisaoId,
      divisao: divisao ?? this.divisao,
      serieId: serieId ?? this.serieId,
      serieNome: serieNome ?? this.serieNome,
      epoca: epoca ?? this.epoca,
      jornadaAtual: jornadaAtual ?? this.jornadaAtual,
      dinheiro: dinheiro ?? this.dinheiro,
      dinheiroTrabalho: dinheiroTrabalho ?? this.dinheiroTrabalho,
      relacaoDirecao: (relacaoDirecao ?? this.relacaoDirecao).clamp(0, 100),
      relacaoBalneario: (relacaoBalneario ?? this.relacaoBalneario).clamp(0, 100),
      relacaoAdeptos: (relacaoAdeptos ?? this.relacaoAdeptos).clamp(0, 100),
      energiaPessoal: (energiaPessoal ?? this.energiaPessoal).clamp(0, 100),
      moralGeral: (moralGeral ?? this.moralGeral).clamp(0, 100),
      formacao: formacao ?? this.formacao,
      tatica: tatica ?? this.tatica,
      posicoesTaticas: posicoesTaticas ?? this.posicoesTaticas,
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
      formaRecente: formaRecente ?? this.formaRecente,
      nivelDisciplina: (nivelDisciplina ?? this.nivelDisciplina).clamp(0, 100),
      nivelLealdade: (nivelLealdade ?? this.nivelLealdade).clamp(0, 100),
      relacaoVidaPessoal:
          (relacaoVidaPessoal ?? this.relacaoVidaPessoal).clamp(0, 100),
      empregoAtual: empregoAtual ?? this.empregoAtual,
      habilidadesJogador: habilidadesJogador ?? this.habilidadesJogador,
      capitaoId: capitaoId ?? this.capitaoId,
      rivalId: rivalId ?? this.rivalId,
      relatorioAdversario: clearRelatorioAdversario
          ? null
          : (relatorioAdversario ?? this.relatorioAdversario),
      espiouEstaSemana: espiouEstaSemana ?? this.espiouEstaSemana,
      ultimaReuniaoJornada: ultimaReuniaoJornada ?? this.ultimaReuniaoJornada,
      promessaEpoca:
          clearPromessaEpoca ? null : (promessaEpoca ?? this.promessaEpoca),
      efeitosAtivos: efeitosAtivos ?? this.efeitosAtivos,
      eventoAgendadoId: clearEventoAgendado
          ? null
          : (eventoAgendadoId ?? this.eventoAgendadoId),
      eventoAgendadoJornada: clearEventoAgendado
          ? null
          : (eventoAgendadoJornada ?? this.eventoAgendadoJornada),
      dilemasRecentes: dilemasRecentes ?? this.dilemasRecentes,
      planoPreJogo: planoPreJogo ?? this.planoPreJogo,
      declaracaoPreJogo: declaracaoPreJogo ?? this.declaracaoPreJogo,
      acaoSemanaFeita: acaoSemanaFeita ?? this.acaoSemanaFeita,
      manchetes: manchetes ?? this.manchetes,
      patrocinador: patrocinador ?? this.patrocinador,
      equipas: equipas ?? this.equipas,
      calendario: calendario ?? this.calendario,
      historico: historico ?? this.historico,
      historicoEpocas: historicoEpocas ?? this.historicoEpocas,
      historicoPosicoes: historicoPosicoes ?? this.historicoPosicoes,
      conquistasDesbloqueadas:
          conquistasDesbloqueadas ?? this.conquistasDesbloqueadas,
      pedidoJogadorId:
          clearPedidoJogador ? null : (pedidoJogadorId ?? this.pedidoJogadorId),
      pedidoJogadorTexto: clearPedidoJogador
          ? null
          : (pedidoJogadorTexto ?? this.pedidoJogadorTexto),
      alertaVidaAmadora: clearAlertaVidaAmadora
          ? null
          : (alertaVidaAmadora ?? this.alertaVidaAmadora),
      bichoPrometido: clearBichoPrometido
          ? null
          : (bichoPrometido ?? this.bichoPrometido),
      tacaPortugalPendente: tacaPortugalPendente ?? this.tacaPortugalPendente,
      tacaPortugalAdversario:
          tacaPortugalAdversario ?? this.tacaPortugalAdversario,
      tacaPortugalForca: tacaPortugalForca ?? this.tacaPortugalForca,
      carreiraJogos: carreiraJogos ?? this.carreiraJogos,
      carreiraVitorias: carreiraVitorias ?? this.carreiraVitorias,
      carreiraEmpates: carreiraEmpates ?? this.carreiraEmpates,
      carreiraDerrotas: carreiraDerrotas ?? this.carreiraDerrotas,
      carreiraGolosJogador: carreiraGolosJogador ?? this.carreiraGolosJogador,
      carreiraAssistenciasJogador:
          carreiraAssistenciasJogador ?? this.carreiraAssistenciasJogador,
      carreiraCortesJogador:
          carreiraCortesJogador ?? this.carreiraCortesJogador,
      tacaDistrital: tacaDistrital ?? this.tacaDistrital,
      trofeus: trofeus ?? this.trofeus,
      propostasTransferencia:
          propostasTransferencia ?? this.propostasTransferencia,
      propostasTreinador: propostasTreinador ?? this.propostasTreinador,
      despedido: despedido ?? this.despedido,
      epocaTerminada: epocaTerminada ?? this.epocaTerminada,
      reformadoComoJogador: reformadoComoJogador ?? this.reformadoComoJogador,
      nomeEstadio: nomeEstadio ?? this.nomeEstadio,
      nivelBancada: (nivelBancada ?? this.nivelBancada).clamp(1, 3),
      staffContratado: clearStaffContratado
          ? null
          : (staffContratado ?? this.staffContratado),
      parceiroAtaqueId: parceiroAtaqueId ?? this.parceiroAtaqueId,
      quimicaOnze: (quimicaOnze ?? this.quimicaOnze).clamp(0, 100),
      preEpocaFeita: preEpocaFeita ?? this.preEpocaFeita,
      tacaRegioesPendente: tacaRegioesPendente ?? this.tacaRegioesPendente,
      tacaRegioesAdversario:
          tacaRegioesAdversario ?? this.tacaRegioesAdversario,
      recordeMaiorGoleadaDiff:
          recordeMaiorGoleadaDiff ?? this.recordeMaiorGoleadaDiff,
      recordeMaiorGoleadaTexto:
          recordeMaiorGoleadaTexto ?? this.recordeMaiorGoleadaTexto,
      recordeSerieInvicta: recordeSerieInvicta ?? this.recordeSerieInvicta,
      serieInvictaAtual: serieInvictaAtual ?? this.serieInvictaAtual,
      recordeMelhorNota: recordeMelhorNota ?? this.recordeMelhorNota,
      desafioAtivoId: desafioAtivoId ?? this.desafioAtivoId,
      desafioTitulo: desafioTitulo ?? this.desafioTitulo,
      desafioObjetivo: desafioObjetivo ?? this.desafioObjetivo,
      desafioConcluido: desafioConcluido ?? this.desafioConcluido,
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
        'dinheiroTrabalho': dinheiroTrabalho,
        'relacaoDirecao': relacaoDirecao,
        'relacaoBalneario': relacaoBalneario,
        'relacaoAdeptos': relacaoAdeptos,
        'energiaPessoal': energiaPessoal,
        'moralGeral': moralGeral,
        'formacao': formacao.name,
        'tatica': tatica.name,
        'posicoesTaticas': posicoesTaticas,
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
        'formaRecente': formaRecente,
        'nivelDisciplina': nivelDisciplina,
        'nivelLealdade': nivelLealdade,
        'relacaoVidaPessoal': relacaoVidaPessoal,
        'empregoAtual': empregoAtual,
        'habilidadesJogador': habilidadesJogador,
        'capitaoId': capitaoId,
        'rivalId': rivalId,
        'relatorioAdversario': relatorioAdversario,
        'espiouEstaSemana': espiouEstaSemana,
        'ultimaReuniaoJornada': ultimaReuniaoJornada,
        'promessaEpoca': promessaEpoca,
        'efeitosAtivos': efeitosAtivos,
        'eventoAgendadoId': eventoAgendadoId,
        'eventoAgendadoJornada': eventoAgendadoJornada,
        'dilemasRecentes': dilemasRecentes,
        'planoPreJogo': planoPreJogo,
        'declaracaoPreJogo': declaracaoPreJogo,
        'acaoSemanaFeita': acaoSemanaFeita,
        'manchetes': manchetes,
        'patrocinador': patrocinador?.toJson(),
        'equipas': equipas.map((e) => e.toJson()).toList(),
        'calendario': calendario.map((f) => f.toJson()).toList(),
        'historico': historico.map((h) => h.toJson()).toList(),
        'historicoEpocas': historicoEpocas.map((s) => s.toJson()).toList(),
        'historicoPosicoes': historicoPosicoes,
        'conquistasDesbloqueadas': conquistasDesbloqueadas,
        'pedidoJogadorId': pedidoJogadorId,
        'pedidoJogadorTexto': pedidoJogadorTexto,
        'alertaVidaAmadora': alertaVidaAmadora,
        'bichoPrometido': bichoPrometido,
        'tacaPortugalPendente': tacaPortugalPendente,
        'tacaPortugalAdversario': tacaPortugalAdversario,
        'tacaPortugalForca': tacaPortugalForca,
        'carreiraJogos': carreiraJogos,
        'carreiraVitorias': carreiraVitorias,
        'carreiraEmpates': carreiraEmpates,
        'carreiraDerrotas': carreiraDerrotas,
        'carreiraGolosJogador': carreiraGolosJogador,
        'carreiraAssistenciasJogador': carreiraAssistenciasJogador,
        'carreiraCortesJogador': carreiraCortesJogador,
        'tacaDistrital': tacaDistrital?.toJson(),
        'trofeus': trofeus.map((t) => t.toJson()).toList(),
        'propostasTransferencia':
            propostasTransferencia.map((p) => p.toJson()).toList(),
        'propostasTreinador':
            propostasTreinador.map((p) => p.toJson()).toList(),
        'despedido': despedido,
        'epocaTerminada': epocaTerminada,
        'reformadoComoJogador': reformadoComoJogador,
        'nomeEstadio': nomeEstadio,
        'nivelBancada': nivelBancada,
        'staffContratado': staffContratado,
        'parceiroAtaqueId': parceiroAtaqueId,
        'quimicaOnze': quimicaOnze,
        'preEpocaFeita': preEpocaFeita,
        'tacaRegioesPendente': tacaRegioesPendente,
        'tacaRegioesAdversario': tacaRegioesAdversario,
        'recordeMaiorGoleadaDiff': recordeMaiorGoleadaDiff,
        'recordeMaiorGoleadaTexto': recordeMaiorGoleadaTexto,
        'recordeSerieInvicta': recordeSerieInvicta,
        'serieInvictaAtual': serieInvictaAtual,
        'recordeMelhorNota': recordeMelhorNota,
        'desafioAtivoId': desafioAtivoId,
        'desafioTitulo': desafioTitulo,
        'desafioObjetivo': desafioObjetivo,
        'desafioConcluido': desafioConcluido,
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
        dinheiroTrabalho: json['dinheiroTrabalho'] as int? ?? 250,
        relacaoDirecao: json['relacaoDirecao'] as int? ?? 60,
        relacaoBalneario: json['relacaoBalneario'] as int? ?? 60,
        relacaoAdeptos: json['relacaoAdeptos'] as int? ?? 60,
        energiaPessoal: json['energiaPessoal'] as int? ?? 90,
        moralGeral: json['moralGeral'] as int? ?? 65,
        formacao: Formation.values.byName(json['formacao'] as String? ?? 'f442'),
        tatica: TacticStyle.values
            .byName(json['tatica'] as String? ?? 'equilibrada'),
        posicoesTaticas: (json['posicoesTaticas'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(
                  k,
                  (v as List<dynamic>).map((n) => (n as num).toDouble()).toList(),
                )),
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
        formaRecente: (json['formaRecente'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        nivelDisciplina: json['nivelDisciplina'] as int? ?? 50,
        nivelLealdade: json['nivelLealdade'] as int? ?? 55,
        relacaoVidaPessoal: json['relacaoVidaPessoal'] as int? ?? 72,
        empregoAtual: json['empregoAtual'] as String? ?? 'cafe_parttime',
        habilidadesJogador:
            (json['habilidadesJogador'] as List<dynamic>? ?? [])
                .map((e) => e as String)
                .toList(),
        capitaoId: json['capitaoId'] as String?,
        rivalId: json['rivalId'] as String?,
        relatorioAdversario: json['relatorioAdversario'] as String?,
        espiouEstaSemana: json['espiouEstaSemana'] as bool? ?? false,
        ultimaReuniaoJornada: json['ultimaReuniaoJornada'] as int? ?? -5,
        promessaEpoca: json['promessaEpoca'] as String?,
        efeitosAtivos: (json['efeitosAtivos'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        eventoAgendadoId: json['eventoAgendadoId'] as String?,
        eventoAgendadoJornada: json['eventoAgendadoJornada'] as int?,
        dilemasRecentes: (json['dilemasRecentes'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        planoPreJogo: json['planoPreJogo'] as String? ?? 'equilibrado',
        declaracaoPreJogo: json['declaracaoPreJogo'] as String? ?? 'humilde',
        acaoSemanaFeita: json['acaoSemanaFeita'] as bool? ?? false,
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
        historicoEpocas: (json['historicoEpocas'] as List<dynamic>? ?? [])
            .map((s) => SeasonHistoryRecord.fromJson(s as Map<String, dynamic>))
            .toList(),
        historicoPosicoes: (json['historicoPosicoes'] as List<dynamic>? ?? [])
            .map((n) => n as int)
            .toList(),
        conquistasDesbloqueadas:
            (json['conquistasDesbloqueadas'] as List<dynamic>? ?? [])
                .map((e) => e as String)
                .toList(),
        pedidoJogadorId: json['pedidoJogadorId'] as String?,
        pedidoJogadorTexto: json['pedidoJogadorTexto'] as String?,
        alertaVidaAmadora: json['alertaVidaAmadora'] as String?,
        bichoPrometido: json['bichoPrometido'] as String?,
        tacaPortugalPendente: json['tacaPortugalPendente'] as bool? ?? false,
        tacaPortugalAdversario: json['tacaPortugalAdversario'] as String?,
        tacaPortugalForca: json['tacaPortugalForca'] as int? ?? 78,
        carreiraJogos: json['carreiraJogos'] as int? ?? 0,
        carreiraVitorias: json['carreiraVitorias'] as int? ?? 0,
        carreiraEmpates: json['carreiraEmpates'] as int? ?? 0,
        carreiraDerrotas: json['carreiraDerrotas'] as int? ?? 0,
        carreiraGolosJogador: json['carreiraGolosJogador'] as int? ?? 0,
        carreiraAssistenciasJogador:
            json['carreiraAssistenciasJogador'] as int? ?? 0,
        carreiraCortesJogador: json['carreiraCortesJogador'] as int? ?? 0,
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
        propostasTreinador:
            (json['propostasTreinador'] as List<dynamic>? ?? [])
                .map((p) => ManagerJobOffer.fromJson(p as Map<String, dynamic>))
                .toList(),
        despedido: json['despedido'] as bool? ?? false,
        epocaTerminada: json['epocaTerminada'] as bool? ?? false,
        reformadoComoJogador: json['reformadoComoJogador'] as bool? ?? false,
        nomeEstadio: json['nomeEstadio'] as String? ?? '',
        nivelBancada: json['nivelBancada'] as int? ?? 1,
        staffContratado: json['staffContratado'] as String?,
        parceiroAtaqueId: json['parceiroAtaqueId'] as String?,
        quimicaOnze: json['quimicaOnze'] as int? ?? 55,
        preEpocaFeita: json['preEpocaFeita'] as bool? ?? false,
        tacaRegioesPendente: json['tacaRegioesPendente'] as bool? ?? false,
        tacaRegioesAdversario: json['tacaRegioesAdversario'] as String?,
        recordeMaiorGoleadaDiff: json['recordeMaiorGoleadaDiff'] as int? ?? 0,
        recordeMaiorGoleadaTexto: json['recordeMaiorGoleadaTexto'] as String?,
        recordeSerieInvicta: json['recordeSerieInvicta'] as int? ?? 0,
        serieInvictaAtual: json['serieInvictaAtual'] as int? ?? 0,
        recordeMelhorNota:
            (json['recordeMelhorNota'] as num?)?.toDouble() ?? 0.0,
        desafioAtivoId: json['desafioAtivoId'] as String?,
        desafioTitulo: json['desafioTitulo'] as String?,
        desafioObjetivo: json['desafioObjetivo'] as String?,
        desafioConcluido: json['desafioConcluido'] as bool? ?? false,
      );
}
