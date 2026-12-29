class Sponsor {
  final String id;
  final String nome;
  final String ramo;
  final int valorPorJogo;
  final int bonusObjetivo;
  final String descricaoObjetivo;
  final int posicaoAlvo;

  const Sponsor({
    required this.id,
    required this.nome,
    required this.ramo,
    required this.valorPorJogo,
    required this.bonusObjetivo,
    required this.descricaoObjetivo,
    required this.posicaoAlvo,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'ramo': ramo,
        'valorPorJogo': valorPorJogo,
        'bonusObjetivo': bonusObjetivo,
        'descricaoObjetivo': descricaoObjetivo,
        'posicaoAlvo': posicaoAlvo,
      };

  factory Sponsor.fromJson(Map<String, dynamic> json) => Sponsor(
        id: json['id'] as String,
        nome: json['nome'] as String,
        ramo: json['ramo'] as String,
        valorPorJogo: json['valorPorJogo'] as int,
        bonusObjetivo: json['bonusObjetivo'] as int,
        descricaoObjetivo: json['descricaoObjetivo'] as String,
        posicaoAlvo: json['posicaoAlvo'] as int,
      );
}
