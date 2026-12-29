import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_futebol/data/club_squads_data.dart';
import 'package:gestor_futebol/data/distrital_data.dart';
import 'package:gestor_futebol/data/portugal_afs_data.dart';
import 'package:gestor_futebol/main.dart';
import 'package:gestor_futebol/models/game_mode.dart';
import 'package:gestor_futebol/services/game_engine.dart';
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
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Distrital FC opens title screen cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DistritalFcApp());
    await tester.pumpAndSettle();

    expect(find.text('DISTRITAL FC'), findsOneWidget);
    expect(find.text('NOVA CARREIRA'), findsOneWidget);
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
  });
}
