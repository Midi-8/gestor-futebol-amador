import 'game_mode.dart';

class DilemmaOption {
  final String texto;
  final String consequenciaTexto;
  final int deltaDirecao;
  final int deltaBalneario;
  final int deltaAdeptos;
  final int deltaDinheiro;
  final int deltaEnergia;
  final int deltaMoral;
  final double riscoLesao;
  final int bonusProximoJogo;
  final int deltaReputacao;
  final int deltaVidaPessoal;
  final int deltaDisciplina;
  final int deltaLealdade;
  final String? ativarEfeito; // ex: 'streaming_local', 'caldeirao_casa', 'staff_fisico', 'adjunto_veterano'
  final String? desbloquearHabilidade; // ex: 'pe_canhao', 'mestre_curva', 'sangue_frio', 'pulmao_aco'
  final String? agendarEventoId; // dilema de consequência daqui a 2-3 jornadas
  final int agendarEmJornadas;

  const DilemmaOption({
    required this.texto,
    required this.consequenciaTexto,
    this.deltaDirecao = 0,
    this.deltaBalneario = 0,
    this.deltaAdeptos = 0,
    this.deltaDinheiro = 0,
    this.deltaEnergia = 0,
    this.deltaMoral = 0,
    this.riscoLesao = 0,
    this.bonusProximoJogo = 0,
    this.deltaReputacao = 0,
    this.deltaVidaPessoal = 0,
    this.deltaDisciplina = 0,
    this.deltaLealdade = 0,
    this.ativarEfeito,
    this.desbloquearHabilidade,
    this.agendarEventoId,
    this.agendarEmJornadas = 2,
  });
}

class DilemmaTrigger {
  final int? minSaldo;
  final int? maxSaldo;
  final int? maxPosicao;
  final int? minPosicao;
  final double? minMediaJogador;
  final bool? requiresDerbi;
  final int? minJornada;
  final int? maxJornada;
  final String? tipoTerreno;

  const DilemmaTrigger({
    this.minSaldo,
    this.maxSaldo,
    this.maxPosicao,
    this.minPosicao,
    this.minMediaJogador,
    this.requiresDerbi,
    this.minJornada,
    this.maxJornada,
    this.tipoTerreno,
  });
}

class DilemmaEvent {
  final String id;
  final String titulo;
  final String descricao;
  final String categoria;
  final GameMode? onlyMode;
  final bool isFollowUpOnly;
  final DilemmaTrigger? trigger;
  final int cooldownEpocas;
  final List<DilemmaOption> opcoes;

  const DilemmaEvent({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.categoria,
    this.onlyMode,
    this.isFollowUpOnly = false,
    this.trigger,
    this.cooldownEpocas = 2,
    required this.opcoes,
  });
}
