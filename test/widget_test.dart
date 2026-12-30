import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_futebol/data/achievements_data.dart';
import 'package:gestor_futebol/data/challenges_data.dart';
import 'package:gestor_futebol/data/club_squads_data.dart';
import 'package:gestor_futebol/data/distrital_data.dart';
import 'package:gestor_futebol/data/portugal_afs_data.dart';
import 'package:gestor_futebol/main.dart';
import 'package:gestor_futebol/models/career_state.dart';
import 'package:gestor_futebol/models/cup_and_transfers.dart';
import 'package:gestor_futebol/models/game_mode.dart';
import 'package:gestor_futebol/models/match_models.dart';
import 'package:gestor_futebol/services/dilemma_engine.dart';
import 'package:gestor_futebol/services/game_engine.dart';
import 'package:gestor_futebol/services/save_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Future.wait([
      PortugalAfsData.ensureLoaded(),
      ClubSquadsData.ensureLoaded(),
    ]);
  });

  setUp(() {
    SaveService.resetCacheForTests();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Raça Distrital opens title screen cleanly and launches 60s onboarding',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DistritalFcApp());
    await tester.pumpAndSettle();

    expect(find.text('RAÇA DISTRITAL'), findsOneWidget);
    expect(find.text('MODO CARREIRA'), findsOneWidget);
    expect(find.text('MODO DESAFIOS'), findsOneWidget);

    await tester.tap(find.text('MODO CARREIRA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Prólogo Distrital'), findsOneWidget);
    expect(find.text('Saltar Prólogo'), findsOneWidget);
  });

  test('All 22 Portuguese Football Associations load from JSON with valid series',
      () {
    expect(PortugalAfsData.associacoes.length, 22);
    int totalSeries = 0;
    int totalClubs = 0;
    for (final af in PortugalAfsData.associacoes) {
      expect(af.divisoes.isNotEmpty, isTrue, reason: af.nome);
      for (final div in af.divisoes) {
        expect(div.series.isNotEmpty, isTrue, reason: '${af.nome} ${div.nome}');
        for (final s in div.series) {
          expect(s.clubes.length >= 3, isTrue,
              reason: '${af.nome} ${div.nome} ${s.nome}');
          totalSeries++;
          totalClubs += s.clubes.length;
        }
      }
    }
    expect(totalSeries >= 60, isTrue);
    expect(totalClubs >= 900, isTrue);

    // Test both even-sized series (AF Porto Elite Série 1) and odd-sized series (AF Ponta Delgada)
    final engine = GameEngine();
    final afPorto = PortugalAfsData.findAssociation('af_porto');
    final elite = PortugalAfsData.findDivision(afPorto, 'af_porto_elite');
    final s1 = elite.findSeries('af_porto_elite_s1');
    final careerEven = engine.createNewCareer(
      mode: GameMode.treinador,
      name: 'Mister Porto',
      associacaoId: afPorto.id,
      divisaoId: elite.id,
      serieId: s1.id,
      selectedTeamId: s1.clubes.first.id,
    );
    expect(careerEven.equipas.length, 16);
    expect(careerEven.totalJornadas, 30);

    final afPd = PortugalAfsData.findAssociation('af_ponta_delgada');
    final sm = afPd.divisoes.first;
    final careerOdd = engine.createNewCareer(
      mode: GameMode.jogador,
      name: 'Craque Açoriano',
      associacaoId: afPd.id,
      divisaoId: sm.id,
      serieId: sm.series.first.id,
      selectedTeamId: sm.series.first.clubes.first.id,
      playerPosition: PlayerPosition.ava,
    );
    expect(careerOdd.equipas.length, 7);
    expect(careerOdd.totalJornadas, 14);

    // Verify real squads loaded for AF Porto (Liga Pro + Elite S1/S2 + Honra S1/S2/S3) and AF Braga (Pró-Nacional)
    expect(ClubSquadsData.realClubsCount, 116);
    final ligaPro = PortugalAfsData.findDivision(afPorto, 'af_porto_ligapro');
    for (final club in ligaPro.series.first.clubes) {
      expect(ClubSquadsData.hasRealSquad(club.id), isTrue,
          reason: 'Missing real squad for ${club.id}');
    }
    for (final s in elite.series) {
      for (final club in s.clubes) {
        expect(ClubSquadsData.hasRealSquad(club.id), isTrue,
            reason: 'Missing real squad for ${club.id}');
      }
    }
    final honraPorto = PortugalAfsData.findDivision(afPorto, 'af_porto_honra');
    for (final s in honraPorto.series) {
      for (final club in s.clubes) {
        expect(ClubSquadsData.hasRealSquad(club.id), isTrue,
            reason: 'Missing real squad for ${club.id}');
      }
    }
    final afBraga = PortugalAfsData.findAssociation('af_braga');
    final proNac = PortugalAfsData.findDivision(afBraga, 'af_braga_pronacional');
    for (final club in proNac.series.first.clubes) {
      expect(ClubSquadsData.hasRealSquad(club.id), isTrue,
          reason: 'Missing real squad for ${club.id}');
    }
    final careerReal = engine.createNewCareer(
      mode: GameMode.treinador,
      name: 'Mister Padroense',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
    );
    expect(careerReal.userTeam.plantel.any((p) => p.nome == 'David Baía'), isTrue);
    expect(careerReal.userTeam.plantel.where((p) => p.titular).length, 11);
  });

  test('Season promises, permanent effects, domino dilemmas and reputation work',
      () {
    final engine = GameEngine();
    final afPorto = PortugalAfsData.findAssociation('af_porto');
    final ligaPro = PortugalAfsData.findDivision(afPorto, 'af_porto_ligapro');
    var career = engine.createNewCareer(
      mode: GameMode.treinador,
      name: 'Mister Decisões',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
    );

    final startMoney = career.dinheiro;
    final (afterPromise, _) = engine.setSeasonPromise(career, 'titulo');
    expect(afterPromise.promessaEpoca, 'titulo');
    expect(afterPromise.dinheiro, startMoney + 600);

    // Domino dilemma: investidor_misterioso schedules cobranca_investidor
    final inv = DistritalData.findDilemmaById('investidor_misterioso')!;
    final (afterInv, _) =
        engine.applyDilemmaOption(afterPromise, inv, inv.opcoes.first);
    expect(afterInv.eventoAgendadoId, 'cobranca_investidor');
    expect(afterInv.eventoAgendadoJornada, afterPromise.jornadaAtual + 3);

    // Permanent effect dilemma: streaming_jogos activates streaming_local and boosts reputation
    final stream = DistritalData.findDilemmaById('streaming_jogos')!;
    final (afterStream, _) = engine.applyDilemmaOption(
      afterInv.copyWith(dilemaResolvidoEstaSemana: false),
      stream,
      stream.opcoes.first,
    );
    expect(afterStream.efeitosAtivos.contains('streaming_local'), isTrue);
    expect(afterStream.reputacao, greaterThan(afterInv.reputacao));

    // Financial expansion: ticket price, bank loan, repayment, bar upgrade, match bonus
    final (afterTicket, _) = engine.setTicketPrice(afterStream, 8);
    expect(afterTicket.precoBilhete, 8);

    final (afterLoan, _) = engine.takeBankLoan(afterTicket);
    expect(afterLoan.dinheiro, afterTicket.dinheiro + 1500);
    expect(afterLoan.dividaBanco, 1800);
    expect(afterLoan.prestacaoJornada, 180);

    final (afterBar, _) = engine.buyItem(afterLoan, 'bar_clube');
    expect(afterBar.nivelBar, 2);

    final (afterBonus, _) = engine.triggerMatchBonus(afterBar);
    expect(afterBonus.premioJogoAtivo, isTrue);
    expect(afterBonus.bonusProximoJogo, greaterThan(afterBar.bonusProximoJogo));

    final (afterRepay, _) = engine.repayBankLoan(
      afterBonus.copyWith(dinheiro: 3000),
    );
    expect(afterRepay.dividaBanco, 0);

    // Dilemma balance protection: voluntary paid choice blocked if broke
    final (brokeAttempt, msg) = engine.applyDilemmaOption(
      afterRepay.copyWith(dinheiro: 10, dilemaResolvidoEstaSemana: false),
      stream,
      stream.opcoes.first,
    );
    expect(brokeAttempt.dilemaResolvidoEstaSemana, isFalse);
    expect(msg.contains('Saldo insuficiente'), isTrue);

    // Auto-11, free custom positioning, player swapping & Sell Player
    final (autoPicked, _) = engine.autoPickBestEleven(
      afterRepay.copyWith(formacao: Formation.f4231),
    );
    expect(autoPicked.userTeam.plantel.where((p) => p.titular).length, 11);
    final starterOne =
        autoPicked.userTeam.plantel.firstWhere((p) => p.titular);
    final movedState =
        engine.updatePlayerPitchPosition(autoPicked, starterOne.id, 0.25, 0.30);
    expect(movedState.posicoesTaticas[starterOne.id], [0.25, 0.30]);
    final benchPlayer =
        movedState.userTeam.plantel.firstWhere((p) => !p.titular);
    final (swappedState, _) =
        engine.swapPlayersInSquad(movedState, starterOne.id, benchPlayer.id);
    expect(swappedState.posicoesTaticas[benchPlayer.id], [0.25, 0.30]);
    expect(
      swappedState.userTeam.plantel
          .firstWhere((p) => p.id == benchPlayer.id)
          .titular,
      isTrue,
    );
    final (afterSale, _) = engine.sellPlayer(autoPicked, benchPlayer.id);
    expect(afterSale.dinheiro, greaterThan(autoPicked.dinheiro));
    expect(
      afterSale.userTeam.plantel.any((p) => p.id == benchPlayer.id),
      isFalse,
    );

    // Red card suspension + Mode-coherent Player finances
    final playerCareer = engine.createNewCareer(
      mode: GameMode.jogador,
      name: 'Craque Teste',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
      playerPosition: PlayerPosition.ava,
    );
    final fx = playerCareer.proximoJogoUsuario!;
    final firstStarter =
        playerCareer.userTeam.plantel.firstWhere((p) => p.titular);
    final isHome1 = fx.homeTeamId == playerCareer.userTeamId;
    final summary = engine.finalizeRound(
      state: playerCareer,
      userFixture: fx,
      homeGoals: isHome1 ? 2 : 1,
      awayGoals: isHome1 ? 1 : 2,
      userPlayerGoals: 1,
      userPlayerAssists: 1,
      matchRating: 8.4,
      redCardPlayerIds: {firstStarter.id},
    );
    // Player mode should NOT receive stadium ticket receipts,
    // and monthly salary is ONLY paid every 4 jornadas (not on round 1)
    expect(
      summary.detalhesFinanceiros.any((l) => l.startsWith('Bilheteira')),
      isFalse,
    );
    expect(
      summary.detalhesFinanceiros.any((l) => l.startsWith('Salário Mensal (4J)')),
      isFalse,
    );
    expect(
      summary.detalhesFinanceiros.any((l) => l.contains('cai daqui a 3 jornada')),
      isTrue,
    );
    expect(
      summary.detalhesFinanceiros.any((l) => l.startsWith('Prémio de Jogo')),
      isTrue,
    );

    // Player promise grants immediate monthly salary raise (no lump sum cash)
    // and differs by field position (GR vs DEF vs MED vs AVA)
    expect(
      GameEngine.playerPromiseInfo(PlayerPosition.gr, 'meta_estrela').shortTitle,
      isNot(GameEngine.playerPromiseInfo(PlayerPosition.ava, 'meta_estrela').shortTitle),
    );
    expect(
      GameEngine.playerPromiseInfo(PlayerPosition.def, 'meta_estrela').shortTitle,
      isNot(GameEngine.playerPromiseInfo(PlayerPosition.med, 'meta_estrela').shortTitle),
    );
    final startPlayerMoney = playerCareer.dinheiro;
    final startSalary = playerCareer.userPlayer!.salarioJogo;
    final (afterPlayerPromise, _) =
        engine.setSeasonPromise(playerCareer, 'meta_estrela');
    expect(afterPlayerPromise.promessaEpoca, 'meta_estrela');
    expect(afterPlayerPromise.dinheiro, startPlayerMoney);
    expect(afterPlayerPromise.userPlayer!.salarioJogo, startSalary + 140);

    // Round 4 IS payday -> monthly salary + monthly job - living cost
    final round4 = afterPlayerPromise.copyWith(jornadaAtual: 4);
    final fx4 = round4.calendario.firstWhere(
      (f) =>
          f.jornada == 4 &&
          (f.homeTeamId == round4.userTeamId ||
              f.awayTeamId == round4.userTeamId),
    );
    final paydaySummary = engine.finalizeRound(
      state: round4,
      userFixture: fx4,
      homeGoals: 1,
      awayGoals: 0,
      userPlayerGoals: 0,
      userPlayerAssists: 0,
      matchRating: 7.2,
    );
    expect(
      paydaySummary.detalhesFinanceiros
          .any((l) => l.startsWith('Salário Mensal Clube (4J):')),
      isTrue,
    );
    expect(
      paydaySummary.detalhesFinanceiros
          .any((l) => l.startsWith('Conta Trabalho')),
      isTrue,
    );
    // Work money is kept separate from Football money and NO early transfer offers on round 4
    expect(paydaySummary.nextState.dinheiroTrabalho, isNot(round4.dinheiroTrabalho));
    expect(paydaySummary.nextState.propostasTransferencia, isEmpty);
    final suspendedPlayer = summary.nextState.userTeam.plantel
        .firstWhere((p) => p.id == firstStarter.id);
    expect(suspendedPlayer.estaSuspenso, isTrue);
    expect(suspendedPlayer.titular, isFalse);

    // Manager scouting, team meeting, captain & Player routine/skills
    final (scouted, _) = engine.scoutNextOpponent(afterSale);
    expect(scouted.espiouEstaSemana, isTrue);
    expect(scouted.relatorioAdversario, isNotNull);

    final (afterMeeting, _) = engine.holdTeamMeeting(scouted, 'unir');
    expect(afterMeeting.relacaoBalneario, greaterThan(scouted.relacaoBalneario));

    final (afterJob, _) = engine.setPlayerJob(playerCareer, 'armazem');
    expect(afterJob.empregoAtual, 'armazem');

    // Merit-based special skills unlock via performance (goals/assists/games) + reject offer
    final meritState = engine.evaluatePlayerSkillUnlocks(
      afterJob.copyWith(
        carreiraGolosJogador: 9,
        carreiraAssistenciasJogador: 6,
        carreiraJogos: 16,
      ),
    );
    expect(meritState.habilidadesJogador.contains('pe_canhao'), isTrue);
    expect(meritState.habilidadesJogador.contains('mestre_curva'), isTrue);
    expect(meritState.habilidadesJogador.contains('pulmao_aco'), isTrue);
    expect(meritState.alcunhaDistrital.isNotEmpty, isTrue);

    final dummyOffer = PlayerTransferOffer(
      toTeamId: meritState.equipas.last.id,
      toTeamName: meritState.equipas.last.nome,
      divisaoNome: meritState.divisao,
      premioAssinatura: 300,
      salarioPorJogo: 320,
    );
    final (afterReject, _) = engine.rejectPlayerTransferOffer(
      meritState.copyWith(propostasTransferencia: [dummyOffer]),
      dummyOffer,
    );
    expect(afterReject.propostasTransferencia, isEmpty);
    expect(afterReject.nivelLealdade, greaterThan(meritState.nivelLealdade));
  });

  test('SaveService verifies checksum, recovers from backup, and engine sanitizes inputs',
      () async {
    final engine = GameEngine();
    final afPorto = PortugalAfsData.findAssociation('af_porto');
    final ligaPro = PortugalAfsData.findDivision(afPorto, 'af_porto_ligapro');
    final career = engine.createNewCareer(
      mode: GameMode.treinador,
      name: '  <Mister>   SuperLongNameExceedingTwentyEightChars  ',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
    );
    expect(career.managerOrPlayerName.contains('<'), isFalse);
    expect(career.managerOrPlayerName.length <= 28, isTrue);

    final save = SaveService();
    await save.saveCareer(career);
    await save.saveCareer(career.copyWith(dinheiro: 9999));

    final loaded = await save.loadCareer();
    expect(loaded, isNotNull);
    expect(loaded!.dinheiro, 9999);

    // Corrupt primary save -> must automatically recover previous valid backup!
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('distrital_fc_career_v1', '{"v":2,"h":"deadbeef","d":"{}"}');
    final recovered = await save.loadCareer();
    expect(recovered, isNotNull);
    expect(recovered!.dinheiro, career.dinheiro);

    // Multi-slot isolation (Slot 1 vs Slot 2) & Export/Import portability
    await save.saveCareer(career.copyWith(dinheiro: 4444), slot: 1);
    final slots = await save.loadAllSlots();
    expect(slots.length, 3);
    expect(slots[0]!.dinheiro, career.dinheiro);
    expect(slots[1]!.dinheiro, 4444);
    expect(slots[2], isNull);

    final code = save.exportCareerCode(slots[1]!);
    expect(code.startsWith('DFC2:'), isTrue);
    final imported = save.importCareerCode(code);
    expect(imported, isNotNull);
    expect(imported!.dinheiro, 4444);
    expect(save.importCareerCode('${code}TAMPERED'), isNull);

    // End-of-season archive & lifetime career totals
    final lastRound = career.copyWith(jornadaAtual: career.totalJornadas);
    final lastFx = lastRound.calendario.firstWhere(
      (f) =>
          f.jornada == lastRound.jornadaAtual &&
          (f.homeTeamId == lastRound.userTeamId ||
              f.awayTeamId == lastRound.userTeamId),
    );
    final isHomeLast = lastFx.homeTeamId == lastRound.userTeamId;
    final endSummary = engine.finalizeRound(
      state: lastRound,
      userFixture: lastFx,
      homeGoals: isHomeLast ? 3 : 0,
      awayGoals: isHomeLast ? 0 : 3,
      userPlayerGoals: 2,
      userPlayerAssists: 1,
      matchRating: 8.8,
    );
    expect(endSummary.nextState.epocaTerminada, isTrue);
    expect(endSummary.nextState.historicoEpocas.length, 1);
    expect(endSummary.nextState.historicoPosicoes.length, 1);
    expect(endSummary.nextState.carreiraJogos, 1);
    expect(endSummary.nextState.carreiraGolosJogador, 2);
    expect(
      endSummary.nextState.conquistasDesbloqueadas.contains('primeira_vitoria'),
      isTrue,
    );

    // Promotion from 1st District division -> Campeonato de Portugal + Taça de Portugal
    final champEquipas = endSummary.nextState.equipas.map((t) {
      if (t.id == endSummary.nextState.userTeamId) {
        return t.copyWith(vitorias: 30, empates: 0, derrotas: 0);
      }
      return t.copyWith(vitorias: 0, empates: 0, derrotas: 30);
    }).toList();
    final promoted = engine.startNextSeason(
      endSummary.nextState.copyWith(equipas: champEquipas),
    );
    expect(promoted.divisaoId, 'nacional_cp');
    expect(promoted.tacaPortugalPendente, isTrue);
    expect(promoted.conquistasDesbloqueadas.contains('rumo_nacionais'), isTrue);

    // Taça de Portugal giant-killing upset
    final afterTP = engine.finalizeTacaPortugalMatch(
      state: promoted,
      won: true,
      userGoals: 2,
      oppGoals: 1,
      matchRating: 9.0,
    );
    expect(afterTP.tacaPortugalPendente, isFalse);
    expect(afterTP.conquistasDesbloqueadas.contains('tomba_gigantes'), isTrue);

    // Deadline Day (-35% bargain star on round 6)
    final deadlineState = promoted.copyWith(jornadaAtual: 6);
    expect(engine.isDeadlineDay(deadlineState), isTrue);
    final dlListings = engine.generateMarketListings(deadlineState);
    expect(
      dlListings.any((l) => l.fromTeamName.contains('DEADLINE DAY')),
      isTrue,
    );

    // Major expansion checks: 90+ dilemmas, 12 mini-games, 20 achievements,
    // pre-match statement & weekly action guard
    expect(DistritalData.todosDilemas.length >= 90, isTrue);
    expect(MiniGameType.values.length, 12);
    expect(AchievementsData.all.length, 21);

    final (afterStmt, stmtMsg) =
        engine.setPreMatchStatement(deadlineState, 'provocar');
    expect(afterStmt.declaracaoPreJogo, 'provocar');
    expect(afterStmt.reputacao, greaterThan(deadlineState.reputacao));
    expect(stmtMsg.isNotEmpty, isTrue);

    final (afterAction, _) =
        engine.applyWeeklyAction(afterStmt.copyWith(acaoSemanaFeita: false), 'acao_socios');
    expect(afterAction.acaoSemanaFeita, isTrue);
    expect(afterAction.relacaoAdeptos, greaterThan(afterStmt.relacaoAdeptos));

    final (blockedAction, blockedMsg) =
        engine.applyWeeklyAction(afterAction, 'analise_video');
    expect(blockedAction.acaoSemanaFeita, isTrue);
    expect(blockedMsg.contains('Já realizaste'), isTrue);

    // Fase 1: Parameterized dilemmas (interpolation, triggers, cooldown, save compat)
    final greve = DistritalData.findDilemmaById('ext_tr_greve_premios')!;
    final resolvedGreve = DilemmaEngine.resolveEvent(greve, afterAction);
    expect(resolvedGreve.titulo.contains('{'), isFalse);
    expect(resolvedGreve.descricao.contains('{'), isFalse);
    expect(resolvedGreve.titulo.contains(afterAction.userTeam.nome), isTrue);

    // Trigger evaluation (saldo, jornada, terreno)
    expect(
      DilemmaEngine.matchesTrigger(
        greve,
        afterAction.copyWith(dinheiro: 5000, jornadaAtual: 5),
      ),
      isFalse,
    );
    expect(
      DilemmaEngine.matchesTrigger(
        greve,
        afterAction.copyWith(dinheiro: 200, jornadaAtual: 5),
      ),
      isTrue,
    );
    final peladoEvent = DistritalData.findDilemmaById('ext_tr_relvado_inundado')!;
    final peladoTeams = afterAction.equipas
        .map((t) => t.id == afterAction.userTeamId
            ? t.copyWith(pitchType: PitchType.pelado)
            : t)
        .toList();
    expect(
      DilemmaEngine.matchesTrigger(
        peladoEvent,
        afterAction.copyWith(equipas: peladoTeams),
      ),
      isTrue,
    );

    // Cooldown across consecutive seasons
    final (afterGreve, _) = engine.applyDilemmaOption(
      afterAction.copyWith(dilemaResolvidoEstaSemana: false, dinheiro: 1000),
      greve,
      greve.opcoes.last,
    );
    expect(afterGreve.dilemasRecentes[greve.id], afterAction.epoca);
    expect(DilemmaEngine.isInCooldown(greve, afterGreve), isTrue);
    expect(
      DilemmaEngine.isInCooldown(
        greve,
        afterGreve.copyWith(epoca: afterAction.epoca + 1),
      ),
      isTrue,
    );
    expect(
      DilemmaEngine.isInCooldown(
        greve,
        afterGreve.copyWith(epoca: afterAction.epoca + 2),
      ),
      isFalse,
    );
    final picked = DilemmaEngine.pickNextDilemma(afterGreve, Random(7));
    expect(picked.id != greve.id, isTrue);

    // Backward compatibility: legacy JSON missing dilemasRecentes decodes cleanly
    final legacyJson = afterGreve.toJson()
      ..remove('dilemasRecentes')
      ..remove('alertaVidaAmadora')
      ..remove('bichoPrometido');
    final decodedLegacy = CareerState.fromJson(legacyJson);
    expect(decodedLegacy.dilemasRecentes, isEmpty);
    expect(decodedLegacy.alertaVidaAmadora, isNull);
    expect(decodedLegacy.bichoPrometido, isNull);

    // Fase 2: PitchType physics/safe parse + O Bicho (boost, win payout, loss penalty)
    expect(PitchType.pelado.injuryMultiplier, greaterThan(PitchType.relvaNatural.injuryMultiplier));
    expect(PitchType.pelado.bounceJitter, greaterThan(0.02));
    expect(PitchType.relvaEncharcada.passFriction, lessThan(0.85));
    expect(PitchType.parseSafe('unknown_old_pitch'), PitchType.sintetico);

    final (withBicho, _) = engine.promiseBicho(afterGreve, 'dinheiro');
    expect(withBicho.bichoPrometido, 'dinheiro');
    expect(withBicho.bonusProximoJogo, greaterThan(afterGreve.bonusProximoJogo));

    final bichoFx = withBicho.proximoJogoUsuario;
    if (bichoFx != null) {
      final isH = bichoFx.homeTeamId == withBicho.userTeamId;
      final bichoWin = engine.finalizeRound(
        state: withBicho.copyWith(dinheiro: 1000),
        userFixture: bichoFx,
        homeGoals: isH ? 2 : 0,
        awayGoals: isH ? 0 : 2,
        userPlayerGoals: 1,
        userPlayerAssists: 0,
        matchRating: 7.8,
      );
      expect(bichoWin.nextState.bichoPrometido, isNull);
      expect(
        bichoWin.detalhesFinanceiros.any((l) => l.contains('O Bicho pago')),
        isTrue,
      );

      final bichoLoss = engine.finalizeRound(
        state: withBicho.copyWith(dinheiro: 1000),
        userFixture: bichoFx,
        homeGoals: isH ? 0 : 2,
        awayGoals: isH ? 2 : 0,
        userPlayerGoals: 0,
        userPlayerAssists: 0,
        matchRating: 5.5,
      );
      expect(bichoLoss.deltaBalneario, lessThan(-5));
    }

    // Fase 3: Money sinks (progressive club fixed costs, promotion bonus, scaled player expenses)
    final baseFixed = GameEngine.clubFixedCostsPerRound(afterGreve);
    final upgradedFixed = GameEngine.clubFixedCostsPerRound(
      afterGreve.copyWith(nivelRelvado: 3, nivelBar: 3, nivelAcademia: 3, epoca: 4),
    );
    expect(upgradedFixed.total, greaterThan(baseFixed.total));

    final basicPlayerExp = GameEngine.playerMonthlyExpenses(
      afterGreve.copyWith(mode: GameMode.jogador, bensPessoais: const []),
    );
    final luxuryPlayerExp = GameEngine.playerMonthlyExpenses(
      afterGreve.copyWith(
        mode: GameMode.jogador,
        bensPessoais: const ['carro', 'relogio', 'cafe_vila'],
      ),
    );
    expect(luxuryPlayerExp.total, greaterThan(basicPlayerExp.total));
    final aptPlayerExp = GameEngine.playerMonthlyExpenses(
      afterGreve.copyWith(
        mode: GameMode.jogador,
        bensPessoais: const ['apartamento'],
      ),
    );
    expect(aptPlayerExp.renda, lessThan(basicPlayerExp.renda));

    // Fase 5: Career transition (Player 35+ -> Manager preserving full history/medals/rivalries)
    final youngPlayer = engine.createNewCareer(
      mode: GameMode.jogador,
      name: 'Veterano Teste',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
      playerPosition: PlayerPosition.ava,
    );
    expect(youngPlayer.podeAssumirBanco, isFalse);
    final (blockedRetire, blockedRetMsg) = engine.retirePlayerToManager(youngPlayer);
    expect(blockedRetire.mode, GameMode.jogador);
    expect(blockedRetMsg.contains('35 anos'), isTrue);

    final agedEquipas = youngPlayer.equipas.map((t) {
      if (t.id != youngPlayer.userTeamId) return t;
      return t.copyWith(
        plantel: t.plantel
            .map((p) => p.id == youngPlayer.userPlayerId
                ? p.copyWith(idade: 36)
                : p)
            .toList(),
      );
    }).toList();
    final veteranPlayer = youngPlayer.copyWith(
      equipas: agedEquipas,
      carreiraJogos: 120,
      carreiraGolosJogador: 64,
      conquistasDesbloqueadas: const ['primeira_vitoria', 'artilheiro_10'],
      manchetes: const ['Manchete antiga preservada!'],
    );
    expect(veteranPlayer.podeAssumirBanco, isTrue);
    final (nowManager, _) = engine.retirePlayerToManager(veteranPlayer);
    expect(nowManager.mode, GameMode.treinador);
    expect(nowManager.reformadoComoJogador, isTrue);
    expect(nowManager.userPlayerId, isNull);
    expect(nowManager.carreiraJogos, 120);
    expect(nowManager.carreiraGolosJogador, 64);
    expect(nowManager.rivalId, veteranPlayer.rivalId);
    expect(nowManager.manchetes.contains('Manchete antiga preservada!'), isTrue);
    expect(nowManager.conquistasDesbloqueadas.contains('lenda_banco'), isTrue);
    expect(nowManager.userTeam.plantel.where((p) => p.titular).length, 11);

    final retireCode = save.exportCareerCode(nowManager);
    final retireReloaded = save.importCareerCode(retireCode);
    expect(retireReloaded, isNotNull);
    expect(retireReloaded!.reformadoComoJogador, isTrue);
    expect(retireReloaded.mode, GameMode.treinador);

    // Mega expansion checks: Pre-Season, Staff, Stadium/Stands, Loan, Renew, Gala, Regioes, Challenges
    final (afterPre, _) = engine.playPreSeasonTournament(nowManager);
    expect(afterPre.preEpocaFeita, isTrue);
    expect(afterPre.quimicaOnze, greaterThan(nowManager.quimicaOnze));

    final (afterStaff, _) = engine.hireStaff(afterPre, 'adjunto');
    expect(afterStaff.staffContratado, 'adjunto');

    final (afterRename, _) = engine.renameStadium(afterStaff, 'Estádio da Raça');
    expect(afterRename.nomeEstadioEfetivo, 'Estádio da Raça');

    final (afterStands, _) = engine.upgradeStands(afterRename);
    expect(afterStands.nivelBancada, 2);

    final (afterLoan, _) = engine.loanNationalPlayer(afterStands);
    expect(afterLoan.userTeam.plantel.length, afterStands.userTeam.plantel.length + 1);

    final firstPid = afterLoan.userTeam.plantel.first.id;
    final (afterRenew, _) = engine.renewPlayerContract(afterLoan, firstPid);
    expect(
      afterRenew.userTeam.plantel.firstWhere((p) => p.id == firstPid).contratoEpocas,
      1,
    );
    expect(
      afterRenew.userTeam.plantel.firstWhere((p) => p.id == firstPid).moral,
      greaterThanOrEqualTo(afterLoan.userTeam.plantel.first.moral),
    );

    final gala = GameEngine.buildSeasonGalaAwards(afterRenew);
    expect(gala.onzeIdeal.isNotEmpty, isTrue);
    expect(gala.jogadorDoAno.isNotEmpty, isTrue);

    final afterRegioes = engine.finalizeTacaRegioesMatch(
      state: afterRenew.copyWith(tacaRegioesPendente: true),
      won: true,
      userGoals: 3,
      oppGoals: 1,
    );
    expect(afterRegioes.tacaRegioesPendente, isFalse);
    expect(afterRegioes.reputacao, greaterThan(afterRenew.reputacao));

    final challenge = engine.createChallengeCareer(ChallengesData.scenarios.first);
    expect(challenge.desafioAtivoId, 'missao_salvacao');
    expect(challenge.jornadaAtual, greaterThan(1));

    // Jan 31 registration cutoff blocks signings and loans after deadline round
    final afterJan31 = afterRenew.copyWith(
      jornadaAtual: GameEngine.registrationDeadlineRound(afterRenew) + 1,
    );
    expect(GameEngine.isRegistrationWindowOpen(afterJan31), isFalse);
    final (_, loanClosedMsg) = engine.loanNationalPlayer(afterJan31);
    expect(loanClosedMsg.contains('31 de Janeiro'), isTrue);
    final marketList = engine.generateMarketListings(afterJan31);
    if (marketList.isNotEmpty) {
      final (_, signClosedMsg) = engine.signPlayer(afterJan31, marketList.first);
      expect(signClosedMsg.contains('31 de Janeiro'), isTrue);
    }

    // 6-round Taça Distrital & realistic MatchScheduleHelper
    final cupRounds = GameEngine.cupTriggerRounds(afterRenew.totalJornadas);
    expect(cupRounds.length, CupRoundState.totalFases);
    expect(afterRenew.tacaDistrital?.faseNome, '1.ª Eliminatória');
    var cupState = afterRenew.copyWith(
      tacaDistrital: afterRenew.tacaDistrital!.copyWith(eliminatoriaPendente: true),
    );
    for (int f = 0; f < CupRoundState.totalFases; f++) {
      cupState = engine.finalizeCupMatch(
        state: cupState.copyWith(
          tacaDistrital: cupState.tacaDistrital!.copyWith(eliminatoriaPendente: true),
        ),
        won: true,
        userGoals: 2,
        oppGoals: 1,
        matchRating: 7.5,
      );
    }
    expect(cupState.tacaDistrital?.campeaoTaca, isTrue);
    expect(cupState.tacaPortugalPendente, isTrue);

    final leagueSched = MatchScheduleHelper.scheduleForLeagueRound(
      epoca: 1,
      jornada: 1,
      totalJornadas: 30,
      homeTeamId: 'af_porto_padroense',
    );
    expect(leagueSched.labelCompleto.contains(':'), isTrue);
    final cupFinalSched = MatchScheduleHelper.scheduleForCupRound(
      epoca: 1,
      triggerRound: 27,
      totalJornadas: 30,
      faseIndex: 5,
    );
    expect(cupFinalSched.diaSemana, 'Dom');
    expect(cupFinalSched.hora, '16:00');

    // Defender tackles tracking & muralha merit unlock via 25 cortes
    final defCareer = engine.createNewCareer(
      mode: GameMode.jogador,
      name: 'Central Raça',
      associacaoId: afPorto.id,
      divisaoId: ligaPro.id,
      serieId: ligaPro.series.first.id,
      selectedTeamId: 'af_porto_padroense',
      playerPosition: PlayerPosition.def,
    );
    final defFx = defCareer.proximoJogoUsuario!;
    final defRes = engine.finalizeRound(
      state: defCareer.copyWith(carreiraCortesJogador: 22),
      userFixture: defFx,
      homeGoals: 1,
      awayGoals: 0,
      userPlayerGoals: 0,
      userPlayerAssists: 0,
      userPlayerTackles: 4,
      matchRating: 7.8,
    );
    expect(defRes.nextState.carreiraCortesJogador, 26);
    expect(defRes.nextState.userPlayer?.cortes, 4);
    expect(defRes.nextState.habilidadesJogador.contains('muralha'), isTrue);
  });
}
