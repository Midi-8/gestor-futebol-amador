import 'dart:math';
import 'club_squads_data.dart';
import '../models/dilemma_event.dart';
import '../models/football_association.dart';
import '../models/game_mode.dart';
import '../models/player.dart';
import '../models/sponsor.dart';
import '../models/team.dart';

class DistritalData {
  static const List<String> divisoes = [
    '2.ª Divisão Distrital',
    '1.ª Divisão Distrital',
    'Divisão de Honra',
  ];

  static const List<String> _primeirosNomes = [
    'João',
    'Miguel',
    'Tiago',
    'Diogo',
    'Rui',
    'André',
    'Pedro',
    'Bruno',
    'Gonçalo',
    'Fábio',
    'Ricardo',
    'Vasco',
    'Nuno',
    'Hugo',
    'Sérgio',
    'Rafael',
    'Duarte',
    'Tomás',
    'Filipe',
    'Ruben',
  ];

  static const List<String> _apelidos = [
    'Silva',
    'Santos',
    'Ferreira',
    'Pereira',
    'Oliveira',
    'Costa',
    'Rodrigues',
    'Martins',
    'Sousa',
    'Almeida',
    'Mendes',
    'Ribeiro',
    'Teixeira',
    'Moreira',
    'Carvalho',
    'Pinto',
    'Lopes',
    'Marques',
    'Gomes',
    'Nunes',
  ];

  static List<Team> createTeamsFromSeries(
    SeriesTemplate series, {
    int seed = 42,
  }) {
    final rng = Random(seed);
    return series.clubes.map((c) {
      final realEntries = ClubSquadsData.getRealSquad(c.id);
      final plantel = (realEntries != null && realEntries.length >= 11)
          ? _buildRealSquad(c.id, c.forcaBase, realEntries, rng)
          : _generateSquad(c.id, c.forcaBase, rng);
      return Team(
        id: c.id,
        nome: c.nome,
        sigla: c.sigla,
        cidade: c.cidade,
        corPrimaria: c.corPrimaria,
        corSecundaria: c.corSecundaria,
        pitchType: c.pitchType,
        forcaBase: c.forcaBase,
        plantel: plantel,
      );
    }).toList();
  }

  static List<Player> _buildRealSquad(
    String teamId,
    int baseStrength,
    List<RealPlayerEntry> entries,
    Random rng,
  ) {
    final built = <Player>[];
    for (int i = 0; i < entries.length; i++) {
      final e = entries[i];
      final pos = e.posicao;
      final jitter = rng.nextInt(9) - 4;
      final base = (baseStrength + jitter).clamp(44, 82);
      int stat(int bonus) => (base + bonus + rng.nextInt(7) - 3).clamp(34, 88);

      built.add(Player(
        id: '${teamId}_rp$i',
        nome: e.nome,
        posicao: pos,
        idade: e.idade ?? (19 + rng.nextInt(14)),
        numero: e.numero,
        remate: stat(pos == PlayerPosition.ava
            ? 7
            : (pos == PlayerPosition.med ? 1 : -8)),
        passe: stat(pos == PlayerPosition.med
            ? 7
            : (pos == PlayerPosition.ava ? 0 : -2)),
        velocidade: stat(pos == PlayerPosition.ava ? 4 : 0),
        defesa: stat(
            pos == PlayerPosition.def || pos == PlayerPosition.gr ? 8 : -10),
        energia: 88 + rng.nextInt(12),
        moral: 66 + rng.nextInt(16),
        titular: false,
      ));
    }

    // Selecionar automaticamente um 11 titular equilibrado (1 GR, 4 DEF, 4 MED, 2 AVA)
    final starterIds = <String>{};
    void pickPos(PlayerPosition pos, int count) {
      final candidates = built
          .where((p) => p.posicao == pos && !starterIds.contains(p.id))
          .toList()
        ..sort((a, b) => b.overall.compareTo(a.overall));
      for (final p in candidates.take(count)) {
        starterIds.add(p.id);
      }
    }

    pickPos(PlayerPosition.gr, 1);
    pickPos(PlayerPosition.def, 4);
    pickPos(PlayerPosition.med, 4);
    pickPos(PlayerPosition.ava, 2);

    // Completar até 11 caso alguma posição tenha menos jogadores
    if (starterIds.length < 11) {
      final rest = built.where((p) => !starterIds.contains(p.id)).toList()
        ..sort((a, b) => b.overall.compareTo(a.overall));
      for (final p in rest.take(11 - starterIds.length)) {
        starterIds.add(p.id);
      }
    }

    final result = built
        .map((p) => p.copyWith(titular: starterIds.contains(p.id)))
        .toList();
    // Ordenar: titulares primeiro, depois por posição
    result.sort((a, b) {
      if (a.titular != b.titular) return a.titular ? -1 : 1;
      return a.posicao.index.compareTo(b.posicao.index);
    });
    return result;
  }

  static List<Team> createTeamsFromDivision(
    DivisionTemplate division, {
    int seed = 42,
  }) {
    return createTeamsFromSeries(division.series.first, seed: seed);
  }

  static List<Team> createInitialTeams({int seed = 42, int divisionTier = 0}) {
    final rng = Random(seed);
    final boost = divisionTier * 6;

    final rawClubs = [
      (
        'cd_vila_nova',
        'CD Vila Nova',
        'VNV',
        'Vila Nova',
        0xFF1B8A5A,
        0xFFFFFFFF,
        PitchType.sintetico,
        56 + boost
      ),
      (
        'gd_ribeira',
        'GD Ribeira',
        'RIB',
        'Ribeira',
        0xFF1D4ED8,
        0xFFFACC15,
        PitchType.pelado,
        53 + boost
      ),
      (
        'ad_monte_real',
        'AD Monte Real',
        'MRL',
        'Monte Real',
        0xFFB91C1C,
        0xFFFFFFFF,
        PitchType.relvaNatural,
        61 + boost
      ),
      (
        'fc_vale_verde',
        'FC Vale Verde',
        'VVD',
        'Vale Verde',
        0xFF047857,
        0xFF111827,
        PitchType.sintetico,
        58 + boost
      ),
      (
        'ud_sao_pedro',
        'UD São Pedro',
        'SPD',
        'São Pedro',
        0xFF7C3AED,
        0xFFFFFFFF,
        PitchType.peladoLama,
        52 + boost
      ),
      (
        'sc_ferreiros',
        'SC Ferreiros',
        'FER',
        'Ferreiros',
        0xFFD97706,
        0xFF111827,
        PitchType.sintetico,
        60 + boost
      ),
      (
        'cf_alvorada',
        'CF Alvorada',
        'ALV',
        'Alvorada',
        0xFF0284C7,
        0xFFFFFFFF,
        PitchType.relvaNatural,
        63 + boost
      ),
      (
        'gd_ponte_velha',
        'GD Ponte Velha',
        'PVL',
        'Ponte Velha',
        0xFFDC2626,
        0xFF111827,
        PitchType.pelado,
        54 + boost
      ),
      (
        'cd_castelo',
        'CD Castelo',
        'CAS',
        'Castelo',
        0xFF0F766E,
        0xFFFDE047,
        PitchType.sintetico,
        59 + boost
      ),
      (
        'ac_serra',
        'AC Serra Alta',
        'SER',
        'Serra Alta',
        0xFF4338CA,
        0xFFFFFFFF,
        PitchType.peladoLama,
        55 + boost
      ),
    ];

    return rawClubs.map((c) {
      final plantel = _generateSquad(c.$1, c.$8, rng);
      return Team(
        id: c.$1,
        nome: c.$2,
        sigla: c.$3,
        cidade: c.$4,
        corPrimaria: c.$5,
        corSecundaria: c.$6,
        pitchType: c.$7,
        forcaBase: c.$8,
        plantel: plantel,
      );
    }).toList();
  }

  static List<Player> _generateSquad(String teamId, int baseStrength, Random rng) {
    final positions = [
      PlayerPosition.gr,
      PlayerPosition.def,
      PlayerPosition.def,
      PlayerPosition.def,
      PlayerPosition.def,
      PlayerPosition.med,
      PlayerPosition.med,
      PlayerPosition.med,
      PlayerPosition.med,
      PlayerPosition.ava,
      PlayerPosition.ava,
      // Suplentes
      PlayerPosition.def,
      PlayerPosition.med,
      PlayerPosition.ava,
    ];

    final usedNames = <String>{};
    return List.generate(positions.length, (i) {
      String nome;
      do {
        nome =
            '${_primeirosNomes[rng.nextInt(_primeirosNomes.length)]} ${_apelidos[rng.nextInt(_apelidos.length)]}';
      } while (usedNames.contains(nome));
      usedNames.add(nome);

      final pos = positions[i];
      final jitter = rng.nextInt(11) - 5;
      final isStarter = i < 11;
      final base = (baseStrength + jitter - (isStarter ? 0 : 4)).clamp(40, 82);

      int stat(int bonus) => (base + bonus + rng.nextInt(7) - 3).clamp(32, 88);

      return Player(
        id: '${teamId}_p$i',
        nome: nome,
        posicao: pos,
        idade: 18 + rng.nextInt(16),
        remate: stat(pos == PlayerPosition.ava ? 7 : (pos == PlayerPosition.med ? 1 : -8)),
        passe: stat(pos == PlayerPosition.med ? 7 : (pos == PlayerPosition.ava ? 0 : -2)),
        velocidade: stat(pos == PlayerPosition.ava ? 4 : 0),
        defesa: stat(pos == PlayerPosition.def || pos == PlayerPosition.gr ? 8 : -10),
        energia: 86 + rng.nextInt(14),
        moral: 64 + rng.nextInt(18),
        titular: isStarter,
      );
    });
  }

  static const List<Sponsor> patrocinadores = [
    Sponsor(
      id: 'talho_ze',
      nome: 'Talho do Zé',
      ramo: 'Comércio Local',
      valorPorJogo: 180,
      bonusObjetivo: 1200,
      descricaoObjetivo: 'Terminar no Top 6 da classificação',
      posicaoAlvo: 6,
    ),
    Sponsor(
      id: 'cafe_central',
      nome: 'Café Central & Bifanas',
      ramo: 'Restauração',
      valorPorJogo: 240,
      bonusObjetivo: 1800,
      descricaoObjetivo: 'Terminar no Top 4 da classificação',
      posicaoAlvo: 4,
    ),
    Sponsor(
      id: 'auto_silva',
      nome: 'Oficina Auto-Silva',
      ramo: 'Automóvel',
      valorPorJogo: 320,
      bonusObjetivo: 3000,
      descricaoObjetivo: 'Subir de divisão (Top 2)',
      posicaoAlvo: 2,
    ),
    Sponsor(
      id: 'construcoes_norte',
      nome: 'Construções Vale & Filhos',
      ramo: 'Construção Civil',
      valorPorJogo: 420,
      bonusObjetivo: 4500,
      descricaoObjetivo: 'Ser Campeão Distrital (1.º lugar)',
      posicaoAlvo: 1,
    ),
  ];

  static const List<DilemmaEvent> dilemas = [
    DilemmaEvent(
      id: 'noitada_sexta',
      titulo: 'Noitada antes do jogo',
      descricao:
          'Um dos titulares foi visto numa festa até às 4h da manhã na véspera do treino de conjunto.',
      categoria: 'Balneário',
      opcoes: [
        DilemmaOption(
          texto: 'Multar e deixar no banco',
          consequenciaTexto:
              'A direção elogiou a disciplina, mas parte do balneário achou excessivo.',
          deltaDirecao: 8,
          deltaBalneario: -7,
          deltaDinheiro: 100,
          deltaMoral: -3,
        ),
        DilemmaOption(
          texto: 'Conversa séria em privado',
          consequenciaTexto:
              'O jogador pediu desculpa e prometeu dar tudo no próximo domingo.',
          deltaBalneario: 6,
          deltaMoral: 4,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Ignorar para não criar mau ambiente',
          consequenciaTexto:
              'O grupo relaxou demasiado e os adeptos comentam falta de rigor.',
          deltaBalneario: 3,
          deltaAdeptos: -6,
          deltaDirecao: -5,
          bonusProximoJogo: -3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'chuva_pelado',
      titulo: 'Temporal no campo',
      descricao:
          'Choveu toda a semana e o campo está encharcado. A equipa pode treinar à chuva ou alugar um pavilhão.',
      categoria: 'Campo',
      opcoes: [
        DilemmaOption(
          texto: 'Treinar na lama à antiga (€0)',
          consequenciaTexto:
              'Ganhaste garra distrital para o próximo jogo, mas a equipa cansou-se.',
          deltaAdeptos: 6,
          deltaEnergia: -10,
          riscoLesao: 0.14,
          bonusProximoJogo: 4,
        ),
        DilemmaOption(
          texto: 'Alugar pavilhão municipal (-€220)',
          consequenciaTexto:
              'Treino técnico limpo e sem lesões. O plantel agradeceu.',
          deltaDinheiro: -220,
          deltaBalneario: 7,
          deltaEnergia: 4,
          deltaMoral: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'arbitro_caseiro',
      titulo: 'Árbitro polémico nomeado',
      descricao:
          'A associação nomeou um árbitro famoso por expulsar quem protesta demasiado.',
      categoria: 'Arbitragem',
      opcoes: [
        DilemmaOption(
          texto: 'Pedir calma total e foco no futebol',
          consequenciaTexto:
              'A equipa entra disciplinada e evita cartões desnecessários.',
          deltaDirecao: 5,
          deltaMoral: 4,
          bonusProximoJogo: 3,
        ),
        DilemmaOption(
          texto: 'Pressionar nas redes sociais do clube',
          consequenciaTexto:
              'Os adeptos adoraram a postura aguerrida, mas a direção levou multa.',
          deltaAdeptos: 10,
          deltaDirecao: -8,
          deltaDinheiro: -150,
          bonusProximoJogo: -2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'jantar_equipa',
      titulo: 'Jantar de francesinhas do plantel',
      descricao:
          'O capitão propôs juntar toda a equipa num jantar para reforçar a união antes da jornada.',
      categoria: 'Balneário',
      opcoes: [
        DilemmaOption(
          texto: 'Pagar a conta do jantar (-€250)',
          consequenciaTexto:
              'Ambiente incrível! O balneário está contigo até ao fim.',
          deltaDinheiro: -250,
          deltaBalneario: 12,
          deltaMoral: 10,
          bonusProximoJogo: 3,
        ),
        DilemmaOption(
          texto: 'Cada um paga o seu',
          consequenciaTexto:
              'Foi um bom convívio sem pesar nas contas.',
          deltaBalneario: 4,
          deltaMoral: 3,
        ),
        DilemmaOption(
          texto: 'Cancelar — foco total na dieta',
          consequenciaTexto:
              'A equipa ficou melhor fisicamente, mas o ambiente arrefeceu.',
          deltaEnergia: 6,
          deltaBalneario: -8,
          deltaMoral: -5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'carrinha_avariada',
      titulo: 'Carrinha do clube avariou',
      descricao:
          'A velha carrinha de 9 lugares não pegou antes da deslocação.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Arranjar já na oficina (-€320)',
          consequenciaTexto:
              'Carrinha pronta a rolar e zero stress para a equipa.',
          deltaDinheiro: -320,
          deltaDirecao: 5,
          deltaBalneario: 5,
        ),
        DilemmaOption(
          texto: 'Ir nos carros particulares dos jogadores',
          consequenciaTexto:
              'Poupaste dinheiro, mas chegaram cansados e apertados.',
          deltaBalneario: -5,
          deltaEnergia: -7,
          bonusProximoJogo: -2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'proposta_rival',
      titulo: 'Sondagem de um rival distrital',
      descricao:
          'Um clube vizinho abordou-te nos bastidores a oferecer um prémio extra se mudares de lado no fim da época.',
      categoria: 'Proposta',
      opcoes: [
        DilemmaOption(
          texto: 'Recusar publicamente e jurar lealdade',
          consequenciaTexto:
              'Os adeptos e a direção ficaram encantados com o teu compromisso!',
          deltaAdeptos: 12,
          deltaDirecao: 10,
          deltaMoral: 6,
        ),
        DilemmaOption(
          texto: 'Usar a proposta para pedir mais verba (+€350)',
          consequenciaTexto:
              'Conseguiste um reforço financeiro, mas a direção ficou desconfiada.',
          deltaDinheiro: 350,
          deltaDirecao: -9,
          deltaAdeptos: -4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'patrocinio_relampago',
      titulo: 'Banca de bifanas no estádio',
      descricao:
          'Um comerciante local quer montar uma roulotte de bifanas junto à bancada no próximo jogo.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar parceria (+€280)',
          consequenciaTexto:
              'Receita extra garantida e bancada animada com cheiro a bifanas!',
          deltaDinheiro: 280,
          deltaAdeptos: 8,
          deltaDirecao: 4,
        ),
        DilemmaOption(
          texto: 'Recusar para manter o recinto mais formal',
          consequenciaTexto:
              'Os sócios mais antigos acharam aborrecido.',
          deltaAdeptos: -5,
          deltaDirecao: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'treino_bolas_paradas',
      titulo: 'Sessão extra de bolas paradas',
      descricao:
          'O adjunto sugere ficar mais 45 minutos após o treino a trabalhar cantos e livres.',
      categoria: 'Treino',
      opcoes: [
        DilemmaOption(
          texto: 'Fazer a sessão extra',
          consequenciaTexto:
              'Bolas paradas afinadas para o jogo, à custa de algum desgaste.',
          deltaEnergia: -8,
          deltaMoral: 4,
          bonusProximoJogo: 5,
          riscoLesao: 0.08,
        ),
        DilemmaOption(
          texto: 'Mandar o grupo descansar',
          consequenciaTexto:
              'Pernas frescas para o fim de semana!',
          deltaEnergia: 10,
          deltaBalneario: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'entrevista_radio',
      titulo: 'Entrevista na rádio local',
      descricao:
          'O programa "Desporto Distrital" ligou em direto para saber a tua ambição esta época.',
      categoria: 'Adeptos',
      opcoes: [
        DilemmaOption(
          texto: 'Prometer futebol ofensivo e lutar pela subida',
          consequenciaTexto:
              'A vila está em êxtase, mas a pressão sobre os resultados aumentou.',
          deltaAdeptos: 11,
          deltaMoral: 6,
          deltaDirecao: 3,
        ),
        DilemmaOption(
          texto: 'Discurso humilde: jogo a jogo',
          consequenciaTexto:
              'A direção gostou do realismo e o balneário ficou tranquilo.',
          deltaDirecao: 6,
          deltaBalneario: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'convite_jogador_pub',
      titulo: 'Anúncio para a barbearia da vila',
      descricao:
          'A barbearia mais famosa da terra quer tirar uma foto contigo com a camisola do clube.',
      categoria: 'Finanças',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar e receber €200',
          consequenciaTexto:
              'Ficaste conhecido na vila e ganhaste um bom extra!',
          deltaDinheiro: 200,
          deltaAdeptos: 8,
          deltaEnergia: -4,
        ),
        DilemmaOption(
          texto: 'Recusar para focar no treino',
          consequenciaTexto:
              'O treinador elogiou a tua dedicação total.',
          deltaDirecao: 7,
          bonusProximoJogo: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'premio_vitoria_balneario',
      titulo: 'Bicho de vitória',
      descricao:
          'Os jogadores perguntam se há prémio especial caso vençam o próximo jogo.',
      categoria: 'Finanças',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Prometer prémio imediato (-€300)',
          consequenciaTexto:
              'O plantel entrou em modo final da Taça! Motivação máxima.',
          deltaDinheiro: -300,
          deltaBalneario: 12,
          deltaMoral: 10,
          bonusProximoJogo: 6,
          deltaReputacao: 3,
        ),
        DilemmaOption(
          texto: 'Explicar que o clube precisa de poupar',
          consequenciaTexto:
              'A direção aplaudiu a gestão responsável, mas o grupo ficou morno.',
          deltaDirecao: 8,
          deltaBalneario: -4,
        ),
      ],
    ),
    // === DILEMAS DE IMPACTO PERMANENTE & EFEITO DOMINÓ ===
    DilemmaEvent(
      id: 'investidor_misterioso',
      titulo: 'Empresário oferece €900 ao clube',
      descricao:
          'Um empresário local quer injetar €900 imediatos nos cofres, mas murmura que "pode vir a pedir um favor desportivo" mais tarde.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar os €900 (risco de cobrança futura)',
          consequenciaTexto:
              'Dinheiro fresco na conta! Mas o empresário ficou com o teu número...',
          deltaDinheiro: 900,
          deltaDirecao: 6,
          agendarEventoId: 'cobranca_investidor',
          agendarEmJornadas: 3,
        ),
        DilemmaOption(
          texto: 'Recusar para manter independência total',
          consequenciaTexto:
              'Sem dinheiro fácil, mas os adeptos e o balneário respeitam a tua integridade.',
          deltaAdeptos: 8,
          deltaBalneario: 6,
          deltaReputacao: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'cobranca_investidor',
      titulo: 'O empresário veio cobrar o favor',
      descricao:
          'Lembra-te dos €900? O empresário apareceu no treino e exige que o sobrinho dele jogue no próximo jogo ou vai exigir o dinheiro de volta.',
      categoria: 'Balneário',
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Ceder e meter o sobrinho em campo',
          consequenciaTexto:
              'Mantiveste o dinheiro, mas o balneário revoltou-se e a equipa perdeu força.',
          deltaBalneario: -16,
          deltaAdeptos: -10,
          deltaReputacao: -8,
          bonusProximoJogo: -6,
        ),
        DilemmaOption(
          texto: 'Bater o pé e devolver €500 para o afastar',
          consequenciaTexto:
              'Custou dinheiro, mas ganhaste respeito eterno no balneário e na bancada!',
          deltaDinheiro: -500,
          deltaBalneario: 14,
          deltaAdeptos: 12,
          deltaReputacao: 10,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'streaming_jogos',
      titulo: 'Canal local quer transmitir os teus jogos',
      descricao:
          'Uma produtora da terra propõe montar câmaras para transmitir todos os jogos em casa em direto por €400 iniciais.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Investir €400 (rende +€110 em cada jogo em casa)',
          consequenciaTexto:
              'Efeito permanente ativado: Streaming Local (+€110/jogo em casa e +visibilidade)!',
          deltaDinheiro: -400,
          deltaAdeptos: 10,
          deltaReputacao: 7,
          ativarEfeito: 'streaming_local',
        ),
        DilemmaOption(
          texto: 'Agora não há verba',
          consequenciaTexto:
              'Mantiveste o orçamento seguro para prioridades imediatas.',
          deltaDirecao: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'pacto_claque',
      titulo: 'Claque pede apoio para tambores e bandeiras',
      descricao:
          'Os adeptos mais ferrenhos querem transformar o campo num inferno para os adversários, mas precisam de €180 para material.',
      categoria: 'Adeptos',
      opcoes: [
        DilemmaOption(
          texto: 'Apoiar a claque (-€180 -> +3 força em casa sempre)',
          consequenciaTexto:
              'Efeito permanente ativado: Caldeirão em Casa (+3 força em todos os jogos caseiros)!',
          deltaDinheiro: -180,
          deltaAdeptos: 15,
          deltaMoral: 6,
          deltaReputacao: 4,
          ativarEfeito: 'caldeirao_casa',
        ),
        DilemmaOption(
          texto: 'Recusar financiamento à claque',
          consequenciaTexto:
              'A direção preferiu evitar confusões, mas a bancada ficou mais fria.',
          deltaDirecao: 5,
          deltaAdeptos: -8,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'staff_fisico',
      titulo: 'Preparador físico disponível na região',
      descricao:
          'Um preparador físico experiente ficou livre e aceita trabalhar contigo até ao fim da época por €350.',
      categoria: 'Treino',
      opcoes: [
        DilemmaOption(
          texto: 'Contratar (-€350 -> menos fadiga e lesões)',
          consequenciaTexto:
              'Efeito permanente ativado: Staff Físico (recuperação mais rápida e metade do risco de lesão)!',
          deltaDinheiro: -350,
          deltaBalneario: 8,
          deltaDirecao: 6,
          deltaReputacao: 5,
          ativarEfeito: 'staff_fisico',
        ),
        DilemmaOption(
          texto: 'Continuar só com o staff atual',
          consequenciaTexto:
              'Poupaste €350, mas terás de gerir o cansaço com mais cuidado.',
        ),
      ],
    ),
    // === EXPANSÃO DE DILEMAS FINANCEIROS, BALNEÁRIO, JOGADOR E EFEITO DOMINÓ ===
    DilemmaEvent(
      id: 'fatura_luz_holofotes',
      titulo: 'Fatura da luz dos holofotes em atraso',
      descricao:
          'Chegou uma carta registada: €420 de eletricidade dos treinos noturnos. Se adiares o pagamento, ameaçam cortar a luz do campo.',
      categoria: 'Finanças',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Pagar já a fatura (-€420)',
          consequenciaTexto:
              'Contas em dia! A direção elogiou o rigor financeiro.',
          deltaDinheiro: -420,
          deltaDirecao: 8,
          deltaReputacao: 3,
        ),
        DilemmaOption(
          texto: 'Adiar pagamento (risco de corte de luz)',
          consequenciaTexto:
              'Ganhaste liquidez agora, mas a empresa deixou um aviso sério...',
          deltaDirecao: -4,
          agendarEventoId: 'corte_energia_campo',
          agendarEmJornadas: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'corte_energia_campo',
      titulo: 'Cortaram a luz do campo de treinos!',
      descricao:
          'A fatura não paga resultou no corte de energia. A equipa não conseguiu treinar à noite e tens de pagar multa de religação.',
      categoria: 'Finanças',
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Pagar dívida + multa (-€580)',
          consequenciaTexto:
              'Luz reposta a tempo do jogo, mas saiu bem mais caro.',
          deltaDinheiro: -580,
          deltaDirecao: -6,
          deltaReputacao: -4,
        ),
        DilemmaOption(
          texto: 'Treinar às escuras com faróis dos carros',
          consequenciaTexto:
              'A história viralizou na distrital! Perdeste organização mas o grupo riu-se.',
          deltaEnergia: -6,
          deltaAdeptos: 6,
          deltaDirecao: -10,
          bonusProximoJogo: -4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'olheiro_bancada',
      titulo: 'Olheiro de divisão superior na bancada',
      descricao:
          'Corre o rumor de que um olheiro da liga acima vai assistir ao teu próximo jogo. Queres apostar tudo na exibição?',
      categoria: 'Proposta',
      opcoes: [
        DilemmaOption(
          texto: 'Dar tudo para impressionar (+força, +desgaste)',
          consequenciaTexto:
              'Preparação intensa! O olheiro vai enviar relatório na próxima semana.',
          deltaEnergia: -8,
          bonusProximoJogo: 5,
          deltaReputacao: 4,
          agendarEventoId: 'relatorio_olheiro',
          agendarEmJornadas: 2,
        ),
        DilemmaOption(
          texto: 'Manter a rotina normal sem pressão',
          consequenciaTexto:
              'Foco sereno e equipa equilibrada.',
          deltaMoral: 4,
          deltaBalneario: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'relatorio_olheiro',
      titulo: 'Relatório do olheiro publicado',
      descricao:
          'O olheiro gostou do que viu no teu trabalho e fala-se do teu nome nos bastidores da Associação!',
      categoria: 'Proposta',
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Aproveitar o destaque para atrair patrocínio (+€450)',
          consequenciaTexto:
              'Empresas locais aproveitaram a fama e reforçaram o apoio!',
          deltaDinheiro: 450,
          deltaReputacao: 8,
          deltaDirecao: 8,
        ),
        DilemmaOption(
          texto: 'Dedicar o elogio ao plantel e adeptos',
          consequenciaTexto:
              'Moral nas nuvens em todo o clube!',
          deltaBalneario: 10,
          deltaAdeptos: 10,
          deltaReputacao: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'apoio_junta_freguesia',
      titulo: 'Subsídio da Junta de Freguesia',
      descricao:
          'A Junta oferece €550 de apoio se o clube organizar uma manhã de futebol aberto para as crianças da escola local.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar e mobilizar o plantel (+€550)',
          consequenciaTexto:
              'Manhã memorável com a comunidade e cofres reforçados!',
          deltaDinheiro: 550,
          deltaAdeptos: 12,
          deltaReputacao: 6,
          deltaEnergia: -6,
        ),
        DilemmaOption(
          texto: 'Recusar para poupar os jogadores',
          consequenciaTexto:
              'Plantel descansado, mas a freguesia ficou desiludida.',
          deltaEnergia: 6,
          deltaAdeptos: -6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'multa_pirotecnia',
      titulo: 'Multa da Associação por tochas na bancada',
      descricao:
          'A Associação aplicou €280 de coima por pirotecnia dos adeptos no último jogo.',
      categoria: 'Finanças',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Pagar a multa e defender os adeptos (-€280)',
          consequenciaTexto:
              'A bancada adora-te, mesmo tendo custado €280 ao clube.',
          deltaDinheiro: -280,
          deltaAdeptos: 10,
          deltaDirecao: -3,
        ),
        DilemmaOption(
          texto: 'Recorrer e censurar publicamente o comportamento',
          consequenciaTexto:
              'Reduziste a multa para €100, mas a claque arrefeceu contigo.',
          deltaDinheiro: -100,
          deltaDirecao: 7,
          deltaAdeptos: -9,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'torneio_festa_vila',
      titulo: 'Jogo amigável na Festa da Vila',
      descricao:
          'A comissão de festas oferece €380 por um jogo de exibição a meio da semana.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Jogar com os titulares (+€380, desgaste físico)',
          consequenciaTexto:
              'Casa cheia e bom encaixe, mas pernas pesadas para domingo.',
          deltaDinheiro: 380,
          deltaAdeptos: 8,
          deltaEnergia: -11,
          riscoLesao: 0.12,
        ),
        DilemmaOption(
          texto: 'Jogar com suplentes e juniores (+€180)',
          consequenciaTexto:
              'Bom dinheiro sem desgastar os titulares e os jovens brilharam!',
          deltaDinheiro: 180,
          deltaBalneario: 7,
          deltaReputacao: 3,
        ),
        DilemmaOption(
          texto: 'Recusar — foco total no campeonato',
          consequenciaTexto:
              'Semana limpa de preparação para o jogo oficial.',
          deltaEnergia: 5,
          deltaDirecao: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'venda_estrela_proposta',
      titulo: 'Oferta de €800 por um titular',
      descricao:
          'Um clube de outra série quer resgatar já um dos teus jogadores mais influentes por €800.',
      categoria: 'Finanças',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar o negócio (+€800, perda desportiva)',
          consequenciaTexto:
              'Cofre muito mais confortável, mas a equipa perdeu peso no campo.',
          deltaDinheiro: 800,
          deltaDirecao: 10,
          deltaAdeptos: -8,
          bonusProximoJogo: -4,
        ),
        DilemmaOption(
          texto: 'Segurar o jogador e rejeitar a proposta',
          consequenciaTexto:
              'Sinal forte de ambição! O balneário e os adeptos aplaudiram.',
          deltaBalneario: 10,
          deltaAdeptos: 9,
          deltaReputacao: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'rifas_clube',
      titulo: 'Campanha de rifas e camisolas retro',
      descricao:
          'Os sócios sugerem lançar uma edição limitada de camisolas retro do clube para angariar fundos.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Produzir lote grande (-€220 agora -> retorno imediato +€520)',
          consequenciaTexto:
              'Esgotaram em 48 horas! Lucro líquido de €300 e orgulho enorme.',
          deltaDinheiro: 300,
          deltaAdeptos: 11,
          deltaReputacao: 5,
        ),
        DilemmaOption(
          texto: 'Fazer apenas rifas simples (+€140)',
          consequenciaTexto:
              'Receita modesta mas sem qualquer risco.',
          deltaDinheiro: 140,
          deltaAdeptos: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'noitada_antes_derbi',
      titulo: 'Convite para sair à noite na sexta',
      descricao:
          'Os amigos convidam-te para uma festa grande na sexta-feira, a menos de 48h do jogo.',
      categoria: 'Balneário',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Ficar em casa a descansar e ver vídeos do adversário',
          consequenciaTexto:
              'Profissionalismo exemplar! Estás fresco e afiado para domingo.',
          deltaEnergia: 10,
          deltaDirecao: 8,
          bonusProximoJogo: 4,
          deltaReputacao: 3,
        ),
        DilemmaOption(
          texto: 'Ir só uma hora para conviver',
          consequenciaTexto:
              'Descontraíste sem exageros.',
          deltaMoral: 6,
          deltaEnergia: -3,
        ),
        DilemmaOption(
          texto: 'Ficar até de madrugada (-€90)',
          consequenciaTexto:
              'Grande festa, mas apareceste no treino com olheiras...',
          deltaDinheiro: -90,
          deltaEnergia: -16,
          deltaDirecao: -10,
          deltaMoral: 10,
          bonusProximoJogo: -5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'patrocinio_chuteiras_pessoal',
      titulo: 'Loja desportiva oferece contrato de imagem',
      descricao:
          'Uma loja de desporto da região quer que uses as chuteiras deles nos jogos e partilhes fotos.',
      categoria: 'Finanças',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Assinar contrato de imagem (+€380)',
          consequenciaTexto:
              'Bom dinheiro na conta e mais visibilidade nas redes!',
          deltaDinheiro: 380,
          deltaReputacao: 6,
          deltaAdeptos: 6,
        ),
        DilemmaOption(
          texto: 'Recusar — prefiro as minhas chuteiras habituais',
          consequenciaTexto:
              'Mantiveste o conforto em campo e o foco no rendimento.',
          bonusProximoJogo: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'colega_pede_emprestimo',
      titulo: 'Colega de equipa pede ajuda financeira',
      descricao:
          'Um colega do balneário teve uma avaria grave no carro e pede-te €180 emprestados até ao fim do mês.',
      categoria: 'Balneário',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Emprestar os €180 sem hesitar',
          consequenciaTexto:
              'O balneário soube do gesto e passaste a ser uma referência no grupo!',
          deltaDinheiro: -180,
          deltaBalneario: 15,
          deltaMoral: 8,
          deltaReputacao: 5,
        ),
        DilemmaOption(
          texto: 'Explicar que também tens despesas',
          consequenciaTexto:
              'Mantiveste a tua poupança intacta, mas ficou um ligeiro mal-estar.',
          deltaBalneario: -5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'podcast_distrital',
      titulo: 'Convite para o Podcast "Futebol à Antiga"',
      descricao:
          'O podcast mais ouvido da tua Associação convidou-te para uma entrevista de 1 hora.',
      categoria: 'Adeptos',
      opcoes: [
        DilemmaOption(
          texto: 'Ir e falar com humor e ambição',
          consequenciaTexto:
              'Episódio recorde de audiências! Reputação e adeptos dispararam.',
          deltaAdeptos: 12,
          deltaReputacao: 8,
          deltaEnergia: -4,
        ),
        DilemmaOption(
          texto: 'Ir e elogiar sobretudo a direção e estrutura',
          consequenciaTexto:
              'A direção adorou a postura institucional.',
          deltaDirecao: 10,
          deltaReputacao: 4,
        ),
        DilemmaOption(
          texto: 'Recusar para trabalhar em silêncio',
          consequenciaTexto:
              'Foco absoluto na preparação do jogo.',
          bonusProximoJogo: 2,
          deltaEnergia: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'conflito_capitao',
      titulo: 'Discussão acesa no treino',
      descricao:
          'Dois titulares desentenderam-se após uma entrada dura na peladinha de quinta-feira.',
      categoria: 'Balneário',
      opcoes: [
        DilemmaOption(
          texto: 'Intervir com pulso firme e multar ambos (+€100)',
          consequenciaTexto:
              'Disciplina imposta! A direção aprovou, mas o balneário ficou tenso.',
          deltaDinheiro: 100,
          deltaDirecao: 7,
          deltaBalneario: -6,
        ),
        DilemmaOption(
          texto: 'Reunir os dois e resolver com diálogo',
          consequenciaTexto:
              'Deram um aperto de mão e o grupo saiu ainda mais unido!',
          deltaBalneario: 11,
          deltaMoral: 7,
          deltaReputacao: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'estagio_fim_semana',
      titulo: 'Mini-estágio numa quinta local',
      descricao:
          'Tens hipótese de levar o plantel para um mini-estágio de 1 dia antes de uma jornada exigente.',
      categoria: 'Treino',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Avançar com o estágio (-€360 -> +6 força e +10 moral)',
          consequenciaTexto:
              'A equipa entra em campo com confiança e organização de outro nível!',
          deltaDinheiro: -360,
          deltaBalneario: 9,
          deltaMoral: 10,
          bonusProximoJogo: 6,
          deltaReputacao: 3,
        ),
        DilemmaOption(
          texto: 'Poupar a verba e preparar no nosso campo',
          consequenciaTexto:
              'Orçamento protegido sem sobressaltos.',
          deltaDirecao: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'bilhetes_socios_gratis',
      titulo: 'Dia do Sócio: entrada livre no estádio?',
      descricao:
          'A direção pergunta se queres abrir os portões gratuitamente no próximo jogo em casa para encher a bancada.',
      categoria: 'Adeptos',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Portas abertas! (-€150 bilheteira, +15 Adeptos, +4 força)',
          consequenciaTexto:
              'Estádio a rebentar pelas costuras! Ambiente incrível em casa.',
          deltaDinheiro: -150,
          deltaAdeptos: 15,
          deltaMoral: 8,
          bonusProximoJogo: 4,
          deltaReputacao: 4,
        ),
        DilemmaOption(
          texto: 'Manter bilheteira normal (+€180 garantidos)',
          consequenciaTexto:
              'Contas saudáveis e receita segura.',
          deltaDinheiro: 180,
          deltaDirecao: 6,
        ),
      ],
    ),
  ];

  static DilemmaEvent? findDilemmaById(String? id) {
    if (id == null) return null;
    for (final d in dilemas) {
      if (d.id == id) return d;
    }
    return null;
  }
}
