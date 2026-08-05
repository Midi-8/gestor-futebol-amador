/// Modelo Clube
/// [Futura integração Supabase] - Esta classe irá mapear diretamente para a tabela "clubes"
class Clube {
  final String id;
  final String nome;
  final String cidade;
  final DateTime dataCriacao;

  const Clube({
    required this.id,
    required this.nome,
    required this.cidade,
    required this.dataCriacao,
  });

  // Serializar para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'cidade': cidade,
      'dataCriacao': dataCriacao.toIso8601String(),
    };
  }

  // Criar a partir de JSON (Map)
  factory Clube.fromJson(Map<String, dynamic> json) {
    return Clube(
      id: json['id'] as String,
      nome: json['nome'] as String,
      cidade: json['cidade'] as String,
      dataCriacao: DateTime.parse(json['dataCriacao'] as String),
    );
  }
}
