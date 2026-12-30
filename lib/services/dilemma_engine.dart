import 'dart:math';
import '../data/distrital_data.dart';
import '../models/career_state.dart';
import '../models/dilemma_event.dart';
import '../models/game_mode.dart';
import '../models/player.dart';

/// Motor de dilemas parametrizados:
/// - Interpola variáveis de contexto ({clube}, {capitao}, {rival}, {posicao}, {saldo}, {jogador_destaque}, {adversario}, {nome}, {divisao})
/// - Avalia triggers contextuais opcionais (saldo, posição, média do jogador, dérbi, jornada, tipo de terreno)
/// - Aplica cooldown multi-época via CareerState.dilemasRecentes para evitar repetições consecutivas
class DilemmaEngine {
  /// Constrói o mapa de variáveis dinâmicas a partir do estado atual da carreira.
  static Map<String, String> buildContextVars(CareerState state) {
    final team = state.userTeam;

    // Capitão (ou jogador mais experiente como fallback seguro)
    String capitao = 'o capitão';
    if (state.capitaoId != null) {
      for (final p in team.plantel) {
        if (p.id == state.capitaoId) {
          capitao = p.nome;
          break;
        }
      }
    }
    if (capitao == 'o capitão' && team.plantel.isNotEmpty) {
      final sortedByExp = List<Player>.from(team.plantel)
        ..sort((a, b) => (b.idade + b.overall).compareTo(a.idade + a.overall));
      capitao = sortedByExp.first.nome;
    }

    // Jogador em destaque (melhor marcador/assistente ou maior OVR)
    String destaque = 'a estrela da equipa';
    if (team.plantel.isNotEmpty) {
      final sortedByImpact = List<Player>.from(team.plantel)
        ..sort((a, b) {
          final impB = (b.golos * 3 + b.assistencias * 2) * 10 + b.overall;
          final impA = (a.golos * 3 + a.assistencias * 2) * 10 + a.overall;
          return impB.compareTo(impA);
        });
      destaque = sortedByImpact.first.nome;
    }

    // Próximo adversário e rival histórico
    final nextFx = state.proximoJogoUsuario;
    String adversario = 'o próximo adversário';
    if (nextFx != null) {
      final oppId = nextFx.homeTeamId == state.userTeamId
          ? nextFx.awayTeamId
          : nextFx.homeTeamId;
      adversario = state.teamById(oppId).nome;
    }

    String rival = adversario;
    if (state.rivalId != null) {
      rival = state.teamById(state.rivalId!).nome;
    }

    final saldoFmt = state.dinheiro < 0
        ? '-€${state.dinheiro.abs()}'
        : '€${state.dinheiro}';

    return {
      '{clube}': team.nome,
      '{capitao}': capitao,
      '{rival}': rival,
      '{adversario}': adversario,
      '{posicao}': '${state.posicaoAtual}.º',
      '{saldo}': saldoFmt,
      '{jogador_destaque}': destaque,
      '{nome}': state.managerOrPlayerName,
      '{divisao}': state.divisao,
    };
  }

  /// Substitui todos os placeholders {var} numa string pelo contexto atual.
  static String resolveText(String template, CareerState state) {
    if (!template.contains('{')) return template;
    final vars = buildContextVars(state);
    var out = template;
    vars.forEach((key, value) {
      if (out.contains(key)) {
        out = out.replaceAll(key, value);
      }
    });
    return out;
  }

  /// Devolve uma cópia do DilemmaEvent com título, descrição e opções interpolados.
  static DilemmaEvent resolveEvent(DilemmaEvent event, CareerState state) {
    final vars = buildContextVars(state);
    String apply(String s) {
      if (!s.contains('{')) return s;
      var out = s;
      vars.forEach((k, v) {
        if (out.contains(k)) out = out.replaceAll(k, v);
      });
      return out;
    }

    return DilemmaEvent(
      id: event.id,
      titulo: apply(event.titulo),
      descricao: apply(event.descricao),
      categoria: event.categoria,
      onlyMode: event.onlyMode,
      isFollowUpOnly: event.isFollowUpOnly,
      trigger: event.trigger,
      cooldownEpocas: event.cooldownEpocas,
      opcoes: event.opcoes
          .map(
            (o) => DilemmaOption(
              texto: apply(o.texto),
              consequenciaTexto: apply(o.consequenciaTexto),
              deltaDirecao: o.deltaDirecao,
              deltaBalneario: o.deltaBalneario,
              deltaAdeptos: o.deltaAdeptos,
              deltaDinheiro: o.deltaDinheiro,
              deltaEnergia: o.deltaEnergia,
              deltaMoral: o.deltaMoral,
              riscoLesao: o.riscoLesao,
              bonusProximoJogo: o.bonusProximoJogo,
              deltaReputacao: o.deltaReputacao,
              deltaVidaPessoal: o.deltaVidaPessoal,
              deltaDisciplina: o.deltaDisciplina,
              deltaLealdade: o.deltaLealdade,
              ativarEfeito: o.ativarEfeito,
              desbloquearHabilidade: o.desbloquearHabilidade,
              agendarEventoId: o.agendarEventoId,
              agendarEmJornadas: o.agendarEmJornadas,
            ),
          )
          .toList(),
    );
  }

  /// Estima a nota média de rendimento do jogador (para triggers `minMediaJogador`).
  static double estimatePlayerMedia(CareerState state) {
    final up = state.userPlayer;
    if (up != null && up.jogos > 0) {
      final gaPerGame = (up.golos + up.assistencias * 0.7) / up.jogos;
      return (6.4 + gaPerGame * 1.4 + (up.moral - 65) * 0.015).clamp(5.0, 9.5);
    }
    return (6.3 + (state.moralGeral - 60) * 0.02 + (state.reputacao - 30) * 0.015)
        .clamp(5.0, 9.0);
  }

  /// Verifica se o próximo jogo do utilizador é um Dérbi contra `rivalId`.
  static bool isNextMatchDerby(CareerState state) {
    if (state.rivalId == null) return false;
    final fx = state.proximoJogoUsuario;
    if (fx == null) return false;
    return fx.homeTeamId == state.rivalId || fx.awayTeamId == state.rivalId;
  }

  /// Avalia se o trigger opcional do dilema corresponde ao estado atual.
  static bool matchesTrigger(DilemmaEvent event, CareerState state) {
    final t = event.trigger;
    if (t == null) return true;

    if (t.minSaldo != null && state.dinheiro < t.minSaldo!) return false;
    if (t.maxSaldo != null && state.dinheiro > t.maxSaldo!) return false;

    final pos = state.posicaoAtual;
    if (t.maxPosicao != null && pos > t.maxPosicao!) return false;
    if (t.minPosicao != null && pos < t.minPosicao!) return false;

    if (t.minJornada != null && state.jornadaAtual < t.minJornada!) return false;
    if (t.maxJornada != null && state.jornadaAtual > t.maxJornada!) return false;

    if (t.requiresDerbi != null && isNextMatchDerby(state) != t.requiresDerbi!) {
      return false;
    }

    if (t.minMediaJogador != null &&
        estimatePlayerMedia(state) < t.minMediaJogador!) {
      return false;
    }

    if (t.tipoTerreno != null) {
      final pitch = state.userTeam.pitchType;
      if (t.tipoTerreno == 'pelado') {
        if (pitch != PitchType.pelado && pitch != PitchType.peladoLama) {
          return false;
        }
      } else if (pitch.name != t.tipoTerreno) {
        return false;
      }
    }

    return true;
  }

  /// Verifica se o dilema está em cooldown (já ocorreu nesta época ou na época anterior).
  static bool isInCooldown(DilemmaEvent event, CareerState state) {
    final lastSeason = state.dilemasRecentes[event.id];
    if (lastSeason == null) return false;
    return (state.epoca - lastSeason) < event.cooldownEpocas;
  }

  /// Seleciona o próximo dilema elegível, priorizando triggers contextuais e respeitando cooldown.
  static DilemmaEvent pickNextDilemma(
    CareerState state,
    Random rng, {
    String? excludeId,
  }) {
    bool baseEligible(DilemmaEvent d) {
      if (d.isFollowUpOnly) return false;
      if (d.onlyMode != null && d.onlyMode != state.mode) return false;
      if (d.id == excludeId) return false;
      final alreadyActive = d.opcoes.any(
        (o) =>
            o.ativarEfeito != null &&
            state.efeitosAtivos.contains(o.ativarEfeito),
      );
      if (alreadyActive) return false;
      return true;
    }

    final pool = DistritalData.todosDilemas
        .where((d) => baseEligible(d) && !isInCooldown(d, state))
        .toList();

    final effectivePool = pool.isNotEmpty
        ? pool
        : DistritalData.todosDilemas.where(baseEligible).toList();

    final contextual = effectivePool
        .where((d) => d.trigger != null && matchesTrigger(d, state))
        .toList();
    final generic = effectivePool.where((d) => d.trigger == null).toList();

    if (contextual.isNotEmpty &&
        (generic.isEmpty || rng.nextDouble() < 0.65)) {
      return contextual[rng.nextInt(contextual.length)];
    }
    if (generic.isNotEmpty) {
      return generic[rng.nextInt(generic.length)];
    }
    return effectivePool[rng.nextInt(effectivePool.length)];
  }
}
