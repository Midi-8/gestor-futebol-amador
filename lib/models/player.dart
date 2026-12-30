import 'game_mode.dart';

class Player {
  final String id;
  final String nome;
  final PlayerPosition posicao;
  final int idade;
  final int? numero;
  final int remate;
  final int passe;
  final int velocidade;
  final int defesa;
  final int energia;
  final int moral;
  final int lesaoJornadas;
  final int suspensoJornadas;
  final int golos;
  final int assistencias;
  final int cortes;
  final int jogos;
  final int amarelos;
  final int vermelhos;
  final int contratoEpocas;
  final int salarioJogo;
  final bool titular;
  final bool isUser;

  const Player({
    required this.id,
    required this.nome,
    required this.posicao,
    required this.idade,
    this.numero,
    required this.remate,
    required this.passe,
    required this.velocidade,
    required this.defesa,
    this.energia = 92,
    this.moral = 70,
    this.lesaoJornadas = 0,
    this.suspensoJornadas = 0,
    this.golos = 0,
    this.assistencias = 0,
    this.cortes = 0,
    this.jogos = 0,
    this.amarelos = 0,
    this.vermelhos = 0,
    this.contratoEpocas = 1,
    this.salarioJogo = 45,
    this.titular = true,
    this.isUser = false,
  });

  bool get estaLesionado => lesaoJornadas > 0;
  bool get estaSuspenso => suspensoJornadas > 0;
  bool get estaIndisponivel => estaLesionado || estaSuspenso;

  int get overall {
    switch (posicao) {
      case PlayerPosition.gr:
        return ((defesa * 0.55) + (passe * 0.2) + (velocidade * 0.15) + (remate * 0.1))
            .round();
      case PlayerPosition.def:
        return ((defesa * 0.45) + (velocidade * 0.25) + (passe * 0.2) + (remate * 0.1))
            .round();
      case PlayerPosition.med:
        return ((passe * 0.4) + (velocidade * 0.2) + (defesa * 0.2) + (remate * 0.2))
            .round();
      case PlayerPosition.ava:
        return ((remate * 0.45) + (velocidade * 0.3) + (passe * 0.15) + (defesa * 0.1))
            .round();
    }
  }

  Player copyWith({
    String? id,
    String? nome,
    PlayerPosition? posicao,
    int? idade,
    int? numero,
    int? remate,
    int? passe,
    int? velocidade,
    int? defesa,
    int? energia,
    int? moral,
    int? lesaoJornadas,
    int? suspensoJornadas,
    int? golos,
    int? assistencias,
    int? cortes,
    int? jogos,
    int? amarelos,
    int? vermelhos,
    int? contratoEpocas,
    int? salarioJogo,
    bool? titular,
    bool? isUser,
  }) {
    return Player(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      posicao: posicao ?? this.posicao,
      idade: idade ?? this.idade,
      numero: numero ?? this.numero,
      remate: (remate ?? this.remate).clamp(25, 99),
      passe: (passe ?? this.passe).clamp(25, 99),
      velocidade: (velocidade ?? this.velocidade).clamp(25, 99),
      defesa: (defesa ?? this.defesa).clamp(25, 99),
      energia: (energia ?? this.energia).clamp(0, 100),
      moral: (moral ?? this.moral).clamp(0, 100),
      lesaoJornadas: (lesaoJornadas ?? this.lesaoJornadas).clamp(0, 10),
      suspensoJornadas: (suspensoJornadas ?? this.suspensoJornadas).clamp(0, 5),
      golos: golos ?? this.golos,
      assistencias: assistencias ?? this.assistencias,
      cortes: cortes ?? this.cortes,
      jogos: jogos ?? this.jogos,
      amarelos: amarelos ?? this.amarelos,
      vermelhos: vermelhos ?? this.vermelhos,
      contratoEpocas: (contratoEpocas ?? this.contratoEpocas).clamp(1, 1),
      salarioJogo: (salarioJogo ?? this.salarioJogo).clamp(15, 1000),
      titular: titular ?? this.titular,
      isUser: isUser ?? this.isUser,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'posicao': posicao.name,
        'idade': idade,
        'numero': numero,
        'remate': remate,
        'passe': passe,
        'velocidade': velocidade,
        'defesa': defesa,
        'energia': energia,
        'moral': moral,
        'lesaoJornadas': lesaoJornadas,
        'suspensoJornadas': suspensoJornadas,
        'golos': golos,
        'assistencias': assistencias,
        'cortes': cortes,
        'jogos': jogos,
        'amarelos': amarelos,
        'vermelhos': vermelhos,
        'contratoEpocas': contratoEpocas,
        'salarioJogo': salarioJogo,
        'titular': titular,
        'isUser': isUser,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        nome: json['nome'] as String,
        posicao: PlayerPosition.values.byName(json['posicao'] as String),
        idade: json['idade'] as int,
        numero: json['numero'] as int?,
        remate: json['remate'] as int,
        passe: json['passe'] as int,
        velocidade: json['velocidade'] as int,
        defesa: json['defesa'] as int,
        energia: json['energia'] as int? ?? 90,
        moral: json['moral'] as int? ?? 70,
        lesaoJornadas: json['lesaoJornadas'] as int? ?? 0,
        suspensoJornadas: json['suspensoJornadas'] as int? ?? 0,
        golos: json['golos'] as int? ?? 0,
        assistencias: json['assistencias'] as int? ?? 0,
        cortes: json['cortes'] as int? ?? 0,
        jogos: json['jogos'] as int? ?? 0,
        amarelos: json['amarelos'] as int? ?? 0,
        vermelhos: json['vermelhos'] as int? ?? 0,
        contratoEpocas: (json['contratoEpocas'] as int? ?? 1).clamp(1, 1),
        salarioJogo: json['salarioJogo'] as int? ?? 45,
        titular: json['titular'] as bool? ?? true,
        isUser: json['isUser'] as bool? ?? false,
      );
}
