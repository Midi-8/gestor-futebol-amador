import '../models/football_association.dart';

class NationalLeaguesData {
  static const String cpDivId = 'nacional_cp';
  static const String liga3DivId = 'nacional_liga3';

  static final SeriesTemplate campeonatoPortugalSeries = SeriesTemplate(
    id: 'nacional_cp_s1',
    nome: 'Série Nacional',
    clubes: [
      'FC Tirsense',
      'SC Salgueiros',
      'SC Beira-Mar',
      'Vitória FC (Setúbal)',
      'O Elvas CAD',
      'Lusitano GC (Évora)',
      'USC Paredes',
      'SC Vianense',
      'AD Camacha',
      'AC Marinhense',
      'Brito SC',
      'UD Santarém',
      'Sertanense FC',
      'CD Cinfães',
    ]
        .map(
          (nome) => ClubTemplate.fromName(
            afId: 'fpf_cp',
            nome: nome,
            tier: 0,
            cidade: 'Portugal',
          ),
        )
        .toList(),
  );

  static final SeriesTemplate liga3Series = SeriesTemplate(
    id: 'nacional_liga3_s1',
    nome: 'Série Nacional',
    clubes: [
      'Académica de Coimbra',
      'CF Os Belenenses',
      'Varzim SC',
      'CD Trofense',
      'SC Covilhã',
      'AD Sanjoanense',
      'Anadia FC',
      'Amarante FC',
      'AD Fafe',
      'SU 1.º Dezembro',
      'Caldas SC',
      'Lusitânia de Lourosa',
      'Atlético CP',
      'SC São João de Ver',
    ]
        .map(
          (nome) => ClubTemplate.fromName(
            afId: 'fpf_l3',
            nome: nome,
            tier: 0,
            cidade: 'Portugal',
          ),
        )
        .toList(),
  );

  static const List<(String id, String nome, int forca)> tacaPortugalGiants = [
    ('tp_fc_porto', 'FC Porto', 84),
    ('tp_sl_benfica', 'SL Benfica', 84),
    ('tp_sporting', 'Sporting CP', 84),
    ('tp_sc_braga', 'SC Braga', 81),
    ('tp_vitoria_sc', 'Vitória SC', 79),
    ('tp_boavista', 'Boavista FC', 76),
    ('tp_rio_ave', 'Rio Ave FC', 76),
    ('tp_gil_vicente', 'Gil Vicente FC', 76),
    ('tp_famalicao', 'FC Famalicão', 77),
    ('tp_moreirense', 'Moreirense FC', 77),
  ];

  static bool isNationalDivision(String divisaoId) =>
      divisaoId == cpDivId || divisaoId == liga3DivId;
}
