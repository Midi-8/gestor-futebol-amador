import 'perfil_utilizador.dart';

/// Modelo Utilizador
/// [Futura integração Supabase] - Esta classe irá mapear para a tabela de utilizadores/perfis no Supabase.
class Utilizador {
  final String id;
  final String nome;
  final String email;
  final PerfilUtilizador perfil;
  final String equipaId;

  const Utilizador({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    required this.equipaId,
  });

  // Serializar para JSON (Map)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
      'perfil': perfil.name,
      'equipaId': equipaId,
    };
  }

  // Criar a partir de JSON (Map)
  factory Utilizador.fromJson(Map<String, dynamic> json) {
    return Utilizador(
      id: json['id'] as String,
      nome: json['nome'] as String,
      email: json['email'] as String,
      perfil: PerfilUtilizador.values.byName(json['perfil'] as String),
      equipaId: json['equipaId'] as String,
    );
  }
}
