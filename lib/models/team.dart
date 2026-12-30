import 'game_mode.dart';
import 'player.dart';

class Team {
  final String id;
  final String nome;
  final String sigla;
  final String cidade;
  final int corPrimaria;
  final int corSecundaria;
  final PitchType pitchType;
  final int forcaBase;
  final int jogos;
  final int vitorias;
  final int empates;
  final int derrotas;
  final int golosMarcados;
  final int golosSofridos;
  final List<Player> plantel;

  const Team({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.cidade,
    required this.corPrimaria,
    required this.corSecundaria,
    required this.pitchType,
    required this.forcaBase,
    this.jogos = 0,
    this.vitorias = 0,
    this.empates = 0,
    this.derrotas = 0,
    this.golosMarcados = 0,
    this.golosSofridos = 0,
    this.plantel = const [],
  });

  int get pontos => (vitorias * 3) + empates;
  int get diferencaGolos => golosMarcados - golosSofridos;

  int get forcaEfetiva {
    if (plantel.isEmpty) return forcaBase;
    final titularesDisponiveis =
        plantel.where((p) => p.titular && !p.estaIndisponivel).toList();
    if (titularesDisponiveis.isEmpty) return (forcaBase - 12).clamp(35, 95);
    final avgOvr = titularesDisponiveis.fold<int>(0, (s, p) => s + p.overall) /
        titularesDisponiveis.length;
    final avgEnergia =
        titularesDisponiveis.fold<int>(0, (s, p) => s + p.energia) /
            titularesDisponiveis.length;
    final energiaFactor = ((avgEnergia - 70) * 0.15).round();
    final faltaJogadoresPenalty =
        (11 - titularesDisponiveis.length).clamp(0, 11) * 4;
    return (avgOvr.round() + energiaFactor - faltaJogadoresPenalty)
        .clamp(35, 95);
  }

  Team copyWith({
    String? id,
    String? nome,
    String? sigla,
    String? cidade,
    int? corPrimaria,
    int? corSecundaria,
    PitchType? pitchType,
    int? forcaBase,
    int? jogos,
    int? vitorias,
    int? empates,
    int? derrotas,
    int? golosMarcados,
    int? golosSofridos,
    List<Player>? plantel,
  }) {
    return Team(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      sigla: sigla ?? this.sigla,
      cidade: cidade ?? this.cidade,
      corPrimaria: corPrimaria ?? this.corPrimaria,
      corSecundaria: corSecundaria ?? this.corSecundaria,
      pitchType: pitchType ?? this.pitchType,
      forcaBase: forcaBase ?? this.forcaBase,
      jogos: jogos ?? this.jogos,
      vitorias: vitorias ?? this.vitorias,
      empates: empates ?? this.empates,
      derrotas: derrotas ?? this.derrotas,
      golosMarcados: golosMarcados ?? this.golosMarcados,
      golosSofridos: golosSofridos ?? this.golosSofridos,
      plantel: plantel ?? this.plantel,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'sigla': sigla,
        'cidade': cidade,
        'corPrimaria': corPrimaria,
        'corSecundaria': corSecundaria,
        'pitchType': pitchType.name,
        'forcaBase': forcaBase,
        'jogos': jogos,
        'vitorias': vitorias,
        'empates': empates,
        'derrotas': derrotas,
        'golosMarcados': golosMarcados,
        'golosSofridos': golosSofridos,
        'plantel': plantel.map((p) => p.toJson()).toList(),
      };

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: json['id'] as String,
        nome: json['nome'] as String,
        sigla: json['sigla'] as String,
        cidade: json['cidade'] as String,
        corPrimaria: json['corPrimaria'] as int,
        corSecundaria: json['corSecundaria'] as int,
        pitchType: PitchType.values.byName(json['pitchType'] as String),
        forcaBase: json['forcaBase'] as int,
        jogos: json['jogos'] as int? ?? 0,
        vitorias: json['vitorias'] as int? ?? 0,
        empates: json['empates'] as int? ?? 0,
        derrotas: json['derrotas'] as int? ?? 0,
        golosMarcados: json['golosMarcados'] as int? ?? 0,
        golosSofridos: json['golosSofridos'] as int? ?? 0,
        plantel: (json['plantel'] as List<dynamic>? ?? [])
            .map((e) => Player.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
