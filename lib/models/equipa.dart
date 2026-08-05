/// Modelo Equipa
/// [Futura integração Supabase] - Esta classe irá mapear diretamente para a tabela "equipas"
class Equipa {
  final String id;
  final String nome;
  final String escalao;
  final String clubeId;

  const Equipa({
    required this.id,
    required this.nome,
    required this.escalao,
    required this.clubeId,
  });

  // Serializar para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'escalao': escalao,
      'clubeId': clubeId,
    };
  }

  // Criar a partir de JSON (Map)
  factory Equipa.fromJson(Map<String, dynamic> json) {
    return Equipa(
      id: json['id'] as String,
      nome: json['nome'] as String,
      escalao: json['escalao'] as String,
      clubeId: json['clubeId'] as String,
    );
  }
}
