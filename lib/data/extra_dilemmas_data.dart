import '../models/dilemma_event.dart';
import '../models/game_mode.dart';

class ExtraDilemmasData {
  static const List<DilemmaEvent> dilemas = [
    // =========================================================
    // 15 DILEMAS — MODO TREINADOR (inclui 4 cadeias dominó)
    // =========================================================
    DilemmaEvent(
      id: 'ext_tr_greve_premios',
      titulo: '{capitao} lidera ameaça de greve no {clube}',
      descricao:
          'Com o cofre em {saldo}, {capitao} bateu à porta do gabinete: os prémios do último mês ainda não caíram e o plantel ameaça não treinar hoje.',
      categoria: 'Balneário',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(maxSaldo: 900, minJornada: 4),
      opcoes: [
        DilemmaOption(
          texto: 'Adiantares tu €320 do caixa do clube',
          consequenciaTexto:
              'A equipa fechou fileiras contigo e treinou com intensidade máxima!',
          deltaDinheiro: -320,
          deltaBalneario: 16,
          deltaMoral: 10,
          deltaDirecao: -4,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Alinhar com a direção e exigir treino normal',
          consequenciaTexto:
              'A direção gostou da postura firme, mas a tensão no balneário subiu.',
          deltaDirecao: 10,
          deltaBalneario: -14,
          deltaDisciplina: 10,
          agendarEventoId: 'ext_tr_greve_followup',
          agendarEmJornadas: 2,
        ),
        DilemmaOption(
          texto: 'Prometer bónus dobrado se vencerem domingo',
          consequenciaTexto:
              'Os jogadores aceitaram a aposta — a pressão para ganhar aumentou!',
          deltaBalneario: 8,
          deltaMoral: 8,
          bonusProximoJogo: 3,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_greve_followup',
      titulo: 'Consequência: os prémios finalmente caíram',
      descricao:
          'Depois do braço-de-ferro da semana passada, a direção regularizou parte das contas e olha agora para a reação do grupo.',
      categoria: 'Balneário',
      onlyMode: GameMode.treinador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Organizar churrasco de reconciliação (-€140)',
          consequenciaTexto:
              'O ambiente ficou limpo outra vez! Todos unidos até ao fim da época.',
          deltaDinheiro: -140,
          deltaBalneario: 18,
          deltaMoral: 12,
        ),
        DilemmaOption(
          texto: 'Pedir profissionalismo e focar já no próximo jogo',
          consequenciaTexto:
              'Resposta fria e disciplinada. Pouca festa, mas muito respeito.',
          deltaDisciplina: 8,
          deltaDirecao: 6,
          deltaBalneario: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_veterano_ex_l1',
      titulo: 'Veterano ex-1.ª Liga oferece-se ao {clube}',
      descricao:
          'Vendo o {clube} em {posicao} lugar na {divisao}, um médio de 36 anos ex-1.ª Liga quer acabar a carreira perto de casa — mas pede cachet de estrela.',
      categoria: 'Mercado',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(minSaldo: 500, maxPosicao: 6),
      opcoes: [
        DilemmaOption(
          texto: 'Fechar acordo já (-€420)',
          consequenciaTexto:
              'Enorme impacto na vila! As bancadas enchem para ver o veterano!',
          deltaDinheiro: -420,
          deltaAdeptos: 15,
          deltaReputacao: 10,
          bonusProximoJogo: 3,
          agendarEventoId: 'ext_tr_veterano_followup',
          agendarEmJornadas: 3,
        ),
        DilemmaOption(
          texto: 'Recusar e apostar nos jovens da casa',
          consequenciaTexto:
              'A direção elogiou o equilíbrio financeiro e o balneário valorizou a coerência.',
          deltaDirecao: 9,
          deltaBalneario: 6,
          deltaLealdade: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_veterano_followup',
      titulo: 'Consequência: o veterano no balneário',
      descricao:
          'O médio ex-1.ª Liga tem resolvido bolas paradas, mas começou a dar palpites sobre a tática durante o intervalo.',
      categoria: 'Balneário',
      onlyMode: GameMode.treinador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Aproveitar a experiência como braço-direito',
          consequenciaTexto:
              'A relação ficou dourada e a equipa ganhou maturidade tática!',
          deltaBalneario: 12,
          deltaMoral: 10,
          bonusProximoJogo: 2,
          deltaDisciplina: -4,
        ),
        DilemmaOption(
          texto: 'Cortar logo: quem manda no banco sou eu',
          consequenciaTexto:
              'Deixaste claro quem lidera. O grupo percebeu a mensagem.',
          deltaDisciplina: 14,
          deltaDirecao: 8,
          deltaBalneario: -8,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_arbitro_polemico',
      titulo: 'Árbitro polémico nomeado para o dérbi vs {rival}',
      descricao:
          'Saiu a nomeação da associação: o árbitro que expulsou dois jogadores do {clube} na época passada vai apitar o clássico frente ao {rival}.',
      categoria: 'Imprensa',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(requiresDerbi: true),
      opcoes: [
        DilemmaOption(
          texto: 'Denunciar a situação na rádio local',
          consequenciaTexto:
              'Os adeptos adoraram a defesa do clube, mas a associação avisou-te!',
          deltaAdeptos: 12,
          deltaDirecao: -8,
          deltaReputacao: 5,
          deltaDisciplina: -8,
        ),
        DilemmaOption(
          texto: 'Pedir calma e zero protestos ao plantel',
          consequenciaTexto:
              'Cabeça fria e foco total no jogo! Risco mínimo de expulsões.',
          deltaDisciplina: 12,
          deltaDirecao: 8,
          deltaBalneario: 5,
          bonusProximoJogo: 1,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_autocarro_avariado',
      titulo: 'Autocarro avariou a 40 km do campo',
      descricao:
          'A camioneta do clube começou a deitar fumo na nacional. Faltam 90 minutos para o jogo fora.',
      categoria: 'Logística',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Chamar táxis e carrinhas privadas (-€240)',
          consequenciaTexto:
              'A equipa chegou a horas, fresca e agradecida pela rápida solução.',
          deltaDinheiro: -240,
          deltaDirecao: 6,
          deltaBalneario: 10,
          deltaEnergia: 4,
        ),
        DilemmaOption(
          texto: 'Esperar pelo reboque e aquecer em cima da hora',
          consequenciaTexto:
              'Chegaram com 15 minutos de margem. Pernas presas e stress!',
          deltaEnergia: -10,
          deltaMoral: -6,
          riscoLesao: 0.25,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_olheiro_bancada',
      titulo: 'Olheiro da Liga 3 vem ver {jogador_destaque}',
      descricao:
          'Com o {clube} em {posicao} lugar, confirmaram-te que um olheiro da Liga 3 está na bancada para observar {jogador_destaque} e a tua organização.',
      categoria: 'Reputação',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(maxPosicao: 4, minJornada: 5),
      opcoes: [
        DilemmaOption(
          texto: 'Dar destaque ao ataque e jogar ofensivo',
          consequenciaTexto:
              'A equipa mostrou futebol atrativo e o teu nome subiu no mercado!',
          deltaReputacao: 9,
          deltaMoral: 8,
          bonusProximoJogo: 2,
          agendarEventoId: 'ext_tr_olheiro_followup',
          agendarEmJornadas: 2,
        ),
        DilemmaOption(
          texto: 'Não dizer nada ao plantel para evitar nervosismo',
          consequenciaTexto:
              'Mantiveste a equipa concentrada e competitiva.',
          deltaDisciplina: 8,
          deltaBalneario: 6,
          deltaReputacao: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_olheiro_followup',
      titulo: 'Consequência: telefonema da Liga 3',
      descricao:
          'O olheiro gostou do que viu e perguntou se aceitas ceder o teu sistema de treino numa palestra paga.',
      categoria: 'Reputação',
      onlyMode: GameMode.treinador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Fazer a palestra e trazer €260 ao clube',
          consequenciaTexto:
              'Ganho financeiro e prestígio nacional para a tua equipa!',
          deltaDinheiro: 260,
          deltaReputacao: 10,
          deltaDirecao: 8,
        ),
        DilemmaOption(
          texto: 'Recusar para guardar segredos táticos',
          consequenciaTexto:
              'O balneário sentiu que defendes a identidade do clube.',
          deltaBalneario: 10,
          deltaLealdade: 8,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_fuga_cafe',
      titulo: 'Fuga de informação antes do jogo com {adversario}',
      descricao:
          'O 11 titular do {clube} e a jogada de bola parada apareceram comentados no café do {adversario} antes do treino de sábado.',
      categoria: 'Balneário',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(minJornada: 4),
      opcoes: [
        DilemmaOption(
          texto: 'Mudar a tática à última hora e trancar o treino',
          consequenciaTexto:
              'Surpreendeste o adversário! Respeito elevado pela tua astúcia.',
          deltaDisciplina: 10,
          bonusProximoJogo: 2,
          deltaEnergia: -6,
        ),
        DilemmaOption(
          texto: 'Fazer frente ao plantel e pedir o culpado',
          consequenciaTexto:
              'O clima arrefeceu, mas ninguém mais voltou a abrir a boca.',
          deltaBalneario: -9,
          deltaDisciplina: 12,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_filho_presidente',
      titulo: 'O presidente quer o filho no 11',
      descricao:
          'No gabinete, o presidente sugeriu com sorriso amarelo que o filho merece ser titular "nem que seja 60 minutos".',
      categoria: 'Direção',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Recusar com educação: joga quem merece',
          consequenciaTexto:
              'Perdeste pontos com o presidente, mas ganhaste o balneário para sempre!',
          deltaDirecao: -12,
          deltaBalneario: 16,
          deltaReputacao: 6,
          agendarEventoId: 'ext_tr_filho_followup',
          agendarEmJornadas: 2,
        ),
        DilemmaOption(
          texto: 'Ceder e dar-lhe minutos no próximo jogo',
          consequenciaTexto:
              'O presidente abriu os cordões à bolsa, mas os jogadores torceram o nariz.',
          deltaDirecao: 14,
          deltaDinheiro: 180,
          deltaBalneario: -12,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_filho_followup',
      titulo: 'Consequência: o filho provou no treino',
      descricao:
          'Chocado com a tua recusa, o miúdo trabalhou o dobro durante toda a semana e foi o melhor do treino de sexta!',
      categoria: 'Direção',
      onlyMode: GameMode.treinador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Premiar o esforço e chamá-lo para o banco',
          consequenciaTexto:
              'Lição de justiça no balneário! Direção e plantel aplaudiram.',
          deltaDirecao: 14,
          deltaBalneario: 10,
          deltaMoral: 8,
        ),
        DilemmaOption(
          texto: 'Manter a hierarquia e pedir mais semanas iguais',
          consequenciaTexto:
              'Exigência máxima! Ninguém duvida do teu critério.',
          deltaDisciplina: 10,
          deltaBalneario: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_relvado_inundado',
      titulo: 'Chuva torrencial inundou o pelado do {clube}',
      descricao:
          'Duas poças gigantes cobrem as alas do campo. O delegado pergunta se queres forçar o jogo contra o {adversario} ou intervir já.',
      categoria: 'Clube',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(tipoTerreno: 'pelado'),
      opcoes: [
        DilemmaOption(
          texto: 'Alugar bombas de água de urgência (-€160)',
          consequenciaTexto:
              'Campo salvo a tempo! Futebol limpo e adeptos felizes!',
          deltaDinheiro: -160,
          deltaAdeptos: 10,
          deltaDirecao: 6,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Jogar na lama mesmo: bola longa e raça!',
          consequenciaTexto:
              'Jogo de luta pura! Muito desgaste físico, mas garra total.',
          deltaEnergia: -8,
          deltaMoral: 6,
          riscoLesao: 0.22,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_provocacao_radio',
      titulo: 'Treinador do {rival} provocou o {clube} na rádio',
      descricao:
          'Na rádio concelhia, o técnico do {rival} disse que o {clube} ({posicao} lugar) "só sabe bater bola para a frente".',
      categoria: 'Imprensa',
      onlyMode: GameMode.treinador,
      trigger: DilemmaTrigger(requiresDerbi: true),
      opcoes: [
        DilemmaOption(
          texto: 'Responder à altura com ironia',
          consequenciaTexto:
              'A vila inteira só fala deste duelo! Bancadas vão ferver!',
          deltaAdeptos: 14,
          deltaReputacao: 6,
          bonusProximoJogo: 2,
          deltaDisciplina: -5,
        ),
        DilemmaOption(
          texto: 'Ignorar e colar o recorte na porta do balneário',
          consequenciaTexto:
              'Motivação silenciosa! O plantel quer dar resposta dentro de campo!',
          deltaBalneario: 10,
          deltaMoral: 10,
          bonusProximoJogo: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_claque_pirotecnia',
      titulo: 'Claque pede autorização para pirotecnia',
      descricao:
          'A claque organizou uma entrada com tochas e potes de fumo para o próximo jogo em casa.',
      categoria: 'Adeptos',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Apoiar o ambiente (risco de multa da AF)',
          consequenciaTexto:
              'Entrada arrepiante que intimidou o rival, mas pagaste uma pequena multa.',
          deltaAdeptos: 15,
          deltaDinheiro: -120,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Pedir bandeiras e cânticos sem fumo',
          consequenciaTexto:
              'Direção satisfeita e bancada bonita sem risco de castigo.',
          deltaDirecao: 8,
          deltaAdeptos: 5,
          deltaDisciplina: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_tr_amigavel_liga3',
      titulo: 'Convite para amigável com equipa de Liga 3',
      descricao:
          'Um emblema da Liga 3 ofereceu-te um amigável a meio da semana com boa bilheteira dividida.',
      categoria: 'Finanças',
      onlyMode: GameMode.treinador,
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar: receita +€350 e visibilidade',
          consequenciaTexto:
              'Excelente teste competitivo e reforço forte no cofre!',
          deltaDinheiro: 350,
          deltaReputacao: 8,
          deltaEnergia: -10,
          riscoLesao: 0.18,
        ),
        DilemmaOption(
          texto: 'Recusar para poupar as pernas para a liga',
          consequenciaTexto:
              'Plantel fresco e focado a 100% na próxima jornada.',
          deltaEnergia: 6,
          deltaMoral: 5,
        ),
      ],
    ),

    // =========================================================
    // 15 DILEMAS — MODO JOGADOR (inclui 4 cadeias dominó + 2 skills)
    // =========================================================
    DilemmaEvent(
      id: 'ext_jg_colega_ciumento',
      titulo: 'Colega ciumento do teu protagonismo no {clube}',
      descricao:
          'Um titular antigo comentou no balneário do {clube} que "só passam a bola ao {nome}". {capitao} olhou para ti à espera de reação.',
      categoria: 'Balneário',
      onlyMode: GameMode.jogador,
      trigger: DilemmaTrigger(minJornada: 4),
      opcoes: [
        DilemmaOption(
          texto: 'Pagar um café depois do treino e falar a sós (-€20)',
          consequenciaTexto:
              'Resolvido de homem para homem! Passaram a entender-se em campo.',
          deltaDinheiro: -20,
          deltaBalneario: 12,
          deltaMoral: 8,
        ),
        DilemmaOption(
          texto: 'Responder em campo com mais trabalho e assistências',
          consequenciaTexto:
              'Ganhaste o respeito do grupo sem entrar em discussões.',
          deltaReputacao: 6,
          deltaDisciplina: 8,
          deltaBalneario: 6,
        ),
        DilemmaOption(
          texto: 'Queixar-te diretamente ao treinador',
          consequenciaTexto:
              'O mister avisou o grupo, mas alguns colegas ficaram desconfiados.',
          deltaBalneario: -10,
          deltaDirecao: 4,
          agendarEventoId: 'ext_jg_colega_followup',
          agendarEmJornadas: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_colega_followup',
      titulo: 'Consequência: pedido de desculpas no túnel',
      descricao:
          'Depois do jogo, o colega veio apertar-te a mão e reconheceu que exagerou na semana passada.',
      categoria: 'Balneário',
      onlyMode: GameMode.jogador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar e focar juntos no objetivo da época',
          consequenciaTexto:
              'O ambiente ficou mais forte do que antes!',
          deltaBalneario: 14,
          deltaMoral: 10,
          deltaLealdade: 6,
        ),
        DilemmaOption(
          texto: 'Manter distância profissional',
          consequenciaTexto:
              'Tudo tranquilo, mas sem grande amizade.',
          deltaDisciplina: 6,
          deltaBalneario: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_podcast_distrital',
      titulo: 'Podcast convida {nome} pela grande forma',
      descricao:
          'Em grande destaque na {divisao} com o {clube} ({posicao} lugar), um podcast distrital convidou-te para falar dos bastidores do balneário.',
      categoria: 'Imprensa',
      onlyMode: GameMode.jogador,
      trigger: DilemmaTrigger(minMediaJogador: 7.0, minJornada: 3),
      opcoes: [
        DilemmaOption(
          texto: 'Ir e elogiar o clube e os adeptos',
          consequenciaTexto:
              'Adeptos encantados e notoriedade a disparar!',
          deltaAdeptos: 12,
          deltaReputacao: 7,
          deltaLealdade: 8,
        ),
        DilemmaOption(
          texto: 'Dizer que sonhas chegar aos nacionais depressa',
          consequenciaTexto:
              'A ambição chamou atenção de olheiros, mas alguns sócios torceram o nariz.',
          deltaReputacao: 10,
          deltaAdeptos: -6,
          deltaLealdade: -8,
          agendarEventoId: 'ext_jg_podcast_followup',
          agendarEmJornadas: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_podcast_followup',
      titulo: 'Consequência: claque pergunta pela tua ambição',
      descricao:
          'O corte da entrevista tornou-se viral e um dirigente pediu que esclarecesses se estás focado na época.',
      categoria: 'Adeptos',
      onlyMode: GameMode.jogador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Garantir compromisso total até ao último jogo',
          consequenciaTexto:
              'A bancada voltou a aplaudir-te de pé!',
          deltaAdeptos: 14,
          deltaDirecao: 8,
          deltaLealdade: 10,
        ),
        DilemmaOption(
          texto: 'Reafirmar que os golos falam por ti',
          consequenciaTexto:
              'Personalidade forte! Pressão alta mas respeito mantido.',
          deltaReputacao: 8,
          deltaMoral: 6,
          bonusProximoJogo: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_patrocinio_loja',
      titulo: 'Patrocínio da loja de desporto da vila',
      descricao:
          'O dono da loja desportiva quer oferecer-te chuteiras e €180 se publicares fotos semanais com o material.',
      categoria: 'Finanças',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Assinar acordo de imagem (+€180)',
          consequenciaTexto:
              'Carteira mais cheia e chuteiras a estrear no domingo!',
          deltaDinheiro: 180,
          deltaReputacao: 5,
          deltaVidaPessoal: -3,
        ),
        DilemmaOption(
          texto: 'Recusar para evitar distrações fora de campo',
          consequenciaTexto:
              'Foco puro no jogo e no descanso.',
          deltaDisciplina: 8,
          deltaEnergia: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_infiltrado_derbi',
      titulo: 'Jogar infiltrado no dérbi contra o {rival}',
      descricao:
          'Sentes uma picada no tornozelo antes do clássico contra o {rival}. O fisioterapeuta do {clube} deixa a decisão nas tuas mãos.',
      categoria: 'Saúde',
      onlyMode: GameMode.jogador,
      trigger: DilemmaTrigger(requiresDerbi: true),
      opcoes: [
        DilemmaOption(
          texto: 'Jogar no sacrifício para ajudar a equipa',
          consequenciaTexto:
              'Adeptos e balneário renderam-se à tua garra! (Risco de agravar lesão)',
          deltaAdeptos: 12,
          deltaBalneario: 12,
          bonusProximoJogo: 2,
          deltaEnergia: -10,
          riscoLesao: 0.35,
        ),
        DilemmaOption(
          texto: 'Descansar e proteger a carreira',
          consequenciaTexto:
              'Recuperação inteligente para render a 100% o resto da época.',
          deltaEnergia: 12,
          deltaVidaPessoal: 6,
          deltaAdeptos: -4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_treino_cabeca_ouro',
      titulo: 'Treino secreto de cabeceamento',
      descricao:
          'O capitão convidou-te para ficar 40 minutos depois do treino a atacar cruzamentos ao primeiro poste.',
      categoria: 'Treino',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Ficar até anoitecer (-7 Energia -> Desbloqueia Cabeça de Ouro!)',
          consequenciaTexto:
              'Dominas agora o jogo aéreo! Habilidade desbloqueada: Cabeça de Ouro (zona verde maior nos cabeceamentos)!',
          deltaEnergia: -7,
          deltaMoral: 8,
          deltaReputacao: 5,
          desbloquearHabilidade: 'cabeca_ouro',
        ),
        DilemmaOption(
          texto: 'Ir para casa jantar com a família',
          consequenciaTexto:
              'Descansaste bem e a vida pessoal agradeceu!',
          deltaEnergia: 8,
          deltaVidaPessoal: 10,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_treino_muralha',
      titulo: 'Clínica defensiva e leitura de jogo',
      descricao:
          'Um antigo guarda-redes e um central convidaram-te para treinar reflexos e leitura de remates de graça.',
      categoria: 'Treino',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar o treino intensivo (-7 Energia -> Desbloqueia Muralha!)',
          consequenciaTexto:
              'Reflexos de gato! Habilidade desbloqueada: Muralha (mais hipóteses de defesa decisiva)!',
          deltaEnergia: -7,
          deltaMoral: 8,
          deltaDisciplina: 8,
          desbloquearHabilidade: 'muralha',
        ),
        DilemmaOption(
          texto: 'Poupar o corpo esta semana',
          consequenciaTexto:
              'Recuperação física garantida para o jogo.',
          deltaEnergia: 9,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_festa_capitao',
      titulo: 'Festa de aniversário de {capitao}',
      descricao:
          'Sábado à noite é o jantar de anos de {capitao}. O plantel do {clube} vai em peso, mas o jogo contra o {adversario} é às 15h de domingo.',
      categoria: 'Vida Pessoal',
      onlyMode: GameMode.jogador,
      trigger: DilemmaTrigger(minJornada: 3),
      opcoes: [
        DilemmaOption(
          texto: 'Ir ao jantar mas sair às 22h30',
          consequenciaTexto:
              'Equilíbrio exemplar! Presença marcada e sono em dia.',
          deltaBalneario: 8,
          deltaDisciplina: 8,
          deltaVidaPessoal: 6,
        ),
        DilemmaOption(
          texto: 'Ficar até tarde a celebrar com o grupo',
          consequenciaTexto:
              'Grande noite de risos, mas acordaste pesado para o jogo.',
          deltaBalneario: 14,
          deltaVidaPessoal: 8,
          deltaEnergia: -12,
          deltaDisciplina: -8,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_proposta_rival',
      titulo: 'Sondagem discreta do {rival}',
      descricao:
          'Um diretor do {rival} mandou mensagem a perguntar se estás feliz no {clube} e se aceitavas falar no fim da época.',
      categoria: 'Mercado',
      onlyMode: GameMode.jogador,
      trigger: DilemmaTrigger(minJornada: 6),
      opcoes: [
        DilemmaOption(
          texto: 'Bloquear a conversa e mostrar lealdade',
          consequenciaTexto:
              'O clube soube da tua postura e os adeptos adoram-te!',
          deltaLealdade: 14,
          deltaAdeptos: 10,
          deltaDirecao: 8,
        ),
        DilemmaOption(
          texto: 'Deixar a porta entreaberta por mais dinheiro',
          consequenciaTexto:
              'Subiste o teu valor de mercado, mas a lealdade baixou.',
          deltaReputacao: 7,
          deltaLealdade: -12,
          deltaDinheiro: 90,
          agendarEventoId: 'ext_jg_rival_followup',
          agendarEmJornadas: 2,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_rival_followup',
      titulo: 'Consequência: boato na bancada',
      descricao:
          'Alguém viu a conversa e perguntou na saída do treino se vais vestir a camisola do rival.',
      categoria: 'Adeptos',
      onlyMode: GameMode.jogador,
      isFollowUpOnly: true,
      opcoes: [
        DilemmaOption(
          texto: 'Negar tudo e bater no símbolo do peito',
          consequenciaTexto:
              'O clima acalmou e os adeptos voltaram a cantar o teu nome.',
          deltaAdeptos: 12,
          deltaLealdade: 8,
        ),
        DilemmaOption(
          texto: 'Dizer que um jogador tem de pensar no futuro',
          consequenciaTexto:
              'Sincero, mas frio. Alguns adeptos ficaram magoados.',
          deltaAdeptos: -8,
          deltaReputacao: 6,
          deltaDisciplina: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_fa_supermercado',
      titulo: 'Encontro com jovens adeptos no supermercado',
      descricao:
          'Um pai pediu-te uma foto e uma palavra de incentivo para o filho que joga nos iniciados e te admira.',
      categoria: 'Vida Pessoal',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Conversar 15 minutos e oferecer bilhete (-€15)',
          consequenciaTexto:
              'Gesto lindo! A vila fala de ti como um exemplo dentro e fora de campo!',
          deltaDinheiro: -15,
          deltaAdeptos: 14,
          deltaVidaPessoal: 10,
          deltaReputacao: 6,
        ),
        DilemmaOption(
          texto: 'Tirar foto rápida e desejar boa sorte',
          consequenciaTexto:
              'Simpático e prático sem perder o ritmo do dia.',
          deltaAdeptos: 6,
          deltaVidaPessoal: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_teste_liga3',
      titulo: 'Empresário promete teste na Liga 3',
      descricao:
          'Um agente desconhecido garante um treino à experiência na Liga 3 se lhe pagares €250 de inscrição.',
      categoria: 'Mercado',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Recusar: cheira a esquema',
          consequenciaTexto:
              'Poupaste €250 e uma desilusão! Mais tarde soubeste que era burla.',
          deltaDisciplina: 10,
          deltaMoral: 6,
          deltaVidaPessoal: 4,
        ),
        DilemmaOption(
          texto: 'Arriscar e pagar (-€250)',
          consequenciaTexto:
              'O teste foi fraco, mas ainda assim ganhaste contacto e rodagem.',
          deltaDinheiro: -250,
          deltaReputacao: 6,
          deltaEnergia: -6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_multa_transito',
      titulo: 'Multa de estacionamento no treino',
      descricao:
          'Estavas atrasado para o treino, deixaste o carro em segunda fila e apanhaste multa à saída.',
      categoria: 'Vida Pessoal',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Pagar logo e assumir o erro (-€60)',
          consequenciaTexto:
              'Menos €60 na conta, mas consciência limpa e foco total.',
          deltaDinheiro: -60,
          deltaDisciplina: 6,
        ),
        DilemmaOption(
          texto: 'Contestar e perder a tarde nos serviços',
          consequenciaTexto:
              'Desgaste enorme que te tirou energia para a semana.',
          deltaEnergia: -10,
          deltaVidaPessoal: -6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_jg_torneio_futsal',
      titulo: 'Convite para torneio de futsal noturno',
      descricao:
          'Os teus amigos de infância inscreveram equipa num torneio de futsal com €150 de prémio.',
      categoria: 'Vida Pessoal',
      onlyMode: GameMode.jogador,
      opcoes: [
        DilemmaOption(
          texto: 'Jogar pelo prémio e pela amizade (+€120)',
          consequenciaTexto:
              'Mataste saudades e faturaste algum, mas sentiste os joelhos!',
          deltaDinheiro: 120,
          deltaVidaPessoal: 10,
          deltaEnergia: -9,
          riscoLesao: 0.25,
        ),
        DilemmaOption(
          texto: 'Ir só ver e apoiar da bancada',
          consequenciaTexto:
              'Amigos felizes e pernas 100% protegidas para o domingo!',
          deltaVidaPessoal: 8,
          deltaDisciplina: 8,
          deltaEnergia: 4,
        ),
      ],
    ),

    // =========================================================
    // 10 DILEMAS — PARTILHADOS (Ambos os modos)
    // =========================================================
    DilemmaEvent(
      id: 'ext_sh_festa_vila',
      titulo: 'Rifas nas festas da vila',
      descricao:
          'A comissão de festas ofereceu uma banca ao clube para vender rifas e camisolas no domingo.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Mobilizar o grupo para participar (+€220)',
          consequenciaTexto:
              'Sucesso total! Caixa reforçada e ligação incrível à comunidade!',
          deltaDinheiro: 220,
          deltaAdeptos: 12,
          deltaEnergia: -5,
        ),
        DilemmaOption(
          texto: 'Mandar só um representante simbólico (+€70)',
          consequenciaTexto:
              'Contribuição modesta mas grupo descansado.',
          deltaDinheiro: 70,
          deltaAdeptos: 4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_iluminacao_campo',
      titulo: 'Falta de luz num poste do campo',
      descricao:
          'Dois refletores fundiram e os treinos noturnos ficaram escuros numa das áreas.',
      categoria: 'Clube',
      opcoes: [
        DilemmaOption(
          texto: 'Reparar já com eletricista (-€190)',
          consequenciaTexto:
              'Treinos impecáveis e menos risco de entorses!',
          deltaDinheiro: -190,
          deltaDirecao: 8,
          deltaMoral: 6,
          bonusProximoJogo: 1,
        ),
        DilemmaOption(
          texto: 'Improvisar treino curto na outra metade',
          consequenciaTexto:
              'Poupança no cofre, mas rendimento semanal mais curto.',
          deltaEnergia: 4,
          deltaMoral: -5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_jornal_local',
      titulo: 'Reportagem sobre a campanha do {clube}',
      descricao:
          'Com o {clube} em {posicao} lugar na {divisao}, um jornalista quer acompanhar {jogador_destaque} e o grupo durante um dia inteiro.',
      categoria: 'Imprensa',
      trigger: DilemmaTrigger(maxPosicao: 4, minJornada: 4),
      opcoes: [
        DilemmaOption(
          texto: 'Abrir as portas todas e dar boas declarações',
          consequenciaTexto:
              'Reportagem fantástica que trouxe visibilidade e novos sócios!',
          deltaAdeptos: 12,
          deltaReputacao: 8,
          deltaDinheiro: 90,
        ),
        DilemmaOption(
          texto: 'Recusar para proteger a privacidade do balneário',
          consequenciaTexto:
              'O grupo gostou de trabalhar longe dos holofotes.',
          deltaBalneario: 10,
          deltaDisciplina: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_sponsor_talho',
      titulo: 'Talho local propõe cabazes semanais',
      descricao:
          'O proprietário do talho ofereceu carne fresca para o jantar de equipa se usar o logótipo nos cartazes.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Aceitar o patrocínio com gosto (+€110)',
          consequenciaTexto:
              'Bons jantares, mais dinheiro em caixa e simpatia local!',
          deltaDinheiro: 110,
          deltaBalneario: 9,
          deltaAdeptos: 6,
        ),
        DilemmaOption(
          texto: 'Pedir contrato só a dinheiro sem contrapartidas',
          consequenciaTexto:
              'Negócio fechado de forma mais fria mas direta (+€80).',
          deltaDinheiro: 80,
          deltaDirecao: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_chuva_equipamentos',
      titulo: 'Equipamentos rasgados após jogo na lama',
      descricao:
          'Metade das camisolas secundárias ficou estragada depois da última batalha campal.',
      categoria: 'Clube',
      opcoes: [
        DilemmaOption(
          texto: 'Encomendar kit novo moderno (-€260)',
          consequenciaTexto:
              'A equipa entra em campo com confiança de clube grande!',
          deltaDinheiro: -260,
          deltaMoral: 10,
          deltaAdeptos: 8,
        ),
        DilemmaOption(
          texto: 'Cosê-los com ajuda dos sócios veteranos',
          consequenciaTexto:
              'Poupança inteligente e espírito de família autêntico!',
          deltaAdeptos: 9,
          deltaBalneario: 6,
          deltaLealdade: 8,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_aniversario_clube',
      titulo: 'Aniversário histórico do clube',
      descricao:
          'O clube celebra mais um ano de fundação nesta semana. A direção espera uma palavra especial.',
      categoria: 'Adeptos',
      opcoes: [
        DilemmaOption(
          texto: 'Abrir o treino às antigas glórias (-€80)',
          consequenciaTexto:
              'Dia emotivo! As lendas passaram mística aos mais novos!',
          deltaDinheiro: -80,
          deltaAdeptos: 15,
          deltaBalneario: 10,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Publicar mensagem sentida nas redes',
          consequenciaTexto:
              'Simples, sincero e sem custos.',
          deltaAdeptos: 7,
          deltaDirecao: 5,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_agua_quente',
      titulo: 'Caldeira dos balneários avariou',
      descricao:
          'O banho pós-jogo está a ser de água fria em pleno inverno. Ninguém está a achar piada.',
      categoria: 'Logística',
      opcoes: [
        DilemmaOption(
          texto: 'Reparação urgente no próprio dia (-€180)',
          consequenciaTexto:
              'Água quente de volta! Moral disparou no balneário!',
          deltaDinheiro: -180,
          deltaBalneario: 12,
          deltaMoral: 8,
        ),
        DilemmaOption(
          texto: 'Esperar pela junta de freguesia na próxima semana',
          consequenciaTexto:
              'Economizaste dinheiro, mas o desconforto pesou na semana.',
          deltaBalneario: -8,
          deltaEnergia: -4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_bilhetes_escolas',
      titulo: 'Campanha de bilhetes grátis para encher o {clube}',
      descricao:
          'A associação local sugere distribuir convites pelas escolas para apoiar o {clube} frente ao {adversario} (saldo atual: {saldo}).',
      categoria: 'Adeptos',
      trigger: DilemmaTrigger(minJornada: 3),
      opcoes: [
        DilemmaOption(
          texto: 'Lançar campanha já (-€40 em impressões)',
          consequenciaTexto:
              'Bancada cheia de famílias e miúdos a puxar pela equipa!',
          deltaDinheiro: -40,
          deltaAdeptos: 16,
          deltaReputacao: 6,
          bonusProximoJogo: 2,
        ),
        DilemmaOption(
          texto: 'Focar apenas nos sócios pagantes',
          consequenciaTexto:
              'Receita estável mas ambiente menos vibrante.',
          deltaDirecao: 6,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_discussao_estacionamento',
      titulo: 'Tensão no parque do estádio do {clube}',
      descricao:
          'Com o {clube} em {posicao} lugar, um sócio exaltado discutiu com {capitao} à saída do campo.',
      categoria: 'Adeptos',
      trigger: DilemmaTrigger(minPosicao: 6, minJornada: 5),
      opcoes: [
        DilemmaOption(
          texto: 'Intervir com calma e acalmar os ânimos',
          consequenciaTexto:
              'Maturidade exemplar! O respeito por ti subiu em todo o clube.',
          deltaAdeptos: 9,
          deltaBalneario: 8,
          deltaReputacao: 6,
        ),
        DilemmaOption(
          texto: 'Seguir em frente e fechar o tema em privado',
          consequenciaTexto:
              'Evitaste escândalo, mas o burburinho durou dois dias.',
          deltaDisciplina: 5,
          deltaAdeptos: -4,
        ),
      ],
    ),
    DilemmaEvent(
      id: 'ext_sh_venda_cachecois',
      titulo: 'Encomenda de cachecóis de edição limitada',
      descricao:
          'Uma fábrica local propõe fazer cachecóis comemorativos da época para vender no bar.',
      categoria: 'Finanças',
      opcoes: [
        DilemmaOption(
          texto: 'Investir no lote (-€150, lucro estimado imediato)',
          consequenciaTexto:
              'Esgotaram em duas horas! Lucro líquido de €260 e vila pintada!',
          deltaDinheiro: 110,
          deltaAdeptos: 13,
          deltaReputacao: 5,
        ),
        DilemmaOption(
          texto: 'Não arriscar stock agora',
          consequenciaTexto:
              'Caixa mantida sem riscos.',
          deltaDirecao: 5,
        ),
      ],
    ),
  ];
}
