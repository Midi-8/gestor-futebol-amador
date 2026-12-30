class AchievementDef {
  final String id;
  final String titulo;
  final String descricao;

  const AchievementDef({
    required this.id,
    required this.titulo,
    required this.descricao,
  });
}

class AchievementsData {
  static const List<AchievementDef> all = [
    AchievementDef(
      id: 'primeira_vitoria',
      titulo: 'Primeira Vitória',
      descricao: 'Conquista a tua primeira vitória oficial.',
    ),
    AchievementDef(
      id: 'em_chamas',
      titulo: 'Em Chamas',
      descricao: 'Alcança 3 vitórias consecutivas no campeonato.',
    ),
    AchievementDef(
      id: 'muralha',
      titulo: 'Muralha Defensiva',
      descricao: 'Vence um jogo oficial sem sofrer golos.',
    ),
    AchievementDef(
      id: 'goleada',
      titulo: 'Chuva de Golos',
      descricao: 'Marca 4 ou mais golos num único jogo.',
    ),
    AchievementDef(
      id: 'rei_derbi',
      titulo: 'Rei do Dérbi',
      descricao: 'Vence um Dérbi ou Clássico Distrital.',
    ),
    AchievementDef(
      id: 'taca_distrital',
      titulo: 'Rei da Taça',
      descricao: 'Conquista a Taça Distrital da tua Associação.',
    ),
    AchievementDef(
      id: 'tomba_gigantes',
      titulo: 'Tomba-Gigantes',
      descricao: 'Elimina um clube da 1.ª Liga na Taça de Portugal!',
    ),
    AchievementDef(
      id: 'campeao_distrital',
      titulo: 'Campeão!',
      descricao: 'Termina uma época em 1.º lugar.',
    ),
    AchievementDef(
      id: 'rumo_nacionais',
      titulo: 'Rumo aos Nacionais',
      descricao: 'Sobe ao Campeonato de Portugal ou Liga 3.',
    ),
    AchievementDef(
      id: 'dobradinha',
      titulo: 'Dobradinha Histórica',
      descricao: 'Vence o Campeonato e a Taça na mesma época.',
    ),
    AchievementDef(
      id: 'magnata',
      titulo: 'Cofres Cheios',
      descricao: 'Atinge €5.000 ou mais em caixa.',
    ),
    AchievementDef(
      id: 'sem_dividas',
      titulo: 'Contas Limpas',
      descricao: 'Liquida um empréstimo bancário por completo.',
    ),
    AchievementDef(
      id: 'lenda_vila',
      titulo: 'Lenda da Vila',
      descricao: 'Atinge 80+ de Reputação.',
    ),
    AchievementDef(
      id: 'mestre_habilidades',
      titulo: 'Craque Completo',
      descricao: 'Desbloqueia 2 ou mais Habilidades Especiais.',
    ),
    AchievementDef(
      id: 'artilheiro_10',
      titulo: 'Matador',
      descricao: 'Chega aos 10 golos acumulados na carreira.',
    ),
    AchievementDef(
      id: 'veterano_25',
      titulo: 'Experiente',
      descricao: 'Completa 25 jogos oficiais na carreira.',
    ),
    AchievementDef(
      id: 'mestre_imprensa',
      titulo: 'Rei da Imprensa',
      descricao: 'Atinge 75+ de Reputação com a tua gestão mediática.',
    ),
    AchievementDef(
      id: 'senhor_tatica',
      titulo: 'Mente Brilhante',
      descricao: 'Atinge 80+ com a Direção e o Balneário em simultâneo.',
    ),
    AchievementDef(
      id: 'colecionador_skills',
      titulo: 'Craque Completo',
      descricao: 'Desbloqueia 3 ou mais Habilidades Especiais.',
    ),
    AchievementDef(
      id: 'muralha_ferro',
      titulo: 'Muralha Distrital',
      descricao: 'Mantém-te invicto nos últimos 5 jogos (sem derrotas).',
    ),
    AchievementDef(
      id: 'lenda_banco',
      titulo: 'Do Relvado ao Banco',
      descricao: 'Pendura as chuteiras e assume o comando técnico do clube.',
    ),
  ];

  static final Map<String, AchievementDef> _byId = {
    for (final a in all) a.id: a,
  };

  static AchievementDef? byId(String id) => _byId[id];
}
