import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/utilizador.dart';
import '../models/perfil_utilizador.dart';

class SupabaseService {
  // [Futura integração Supabase] - Centraliza todas as chamadas de infraestrutura direta
  
  // Obter o cliente do Supabase
  SupabaseClient get client => Supabase.instance.client;

  // Inicializar Supabase com chaves do .env
  Future<void> initialize() async {
    var url = dotenv.env['SUPABASE_URL'];
    final anonKey = dotenv.env['SUPABASE_ANON_KEY'];

    debugPrint('URL DO SUPABASE CARREGADA ORIGINAL: $url');
    
    // Sanitização automática da URL caso termine em /rest/v1/ ou /rest/v1
    if (url != null) {
      if (url.endsWith('/rest/v1/')) {
        url = url.substring(0, url.length - 9);
        debugPrint('URL DO SUPABASE SANITIZADA (removido /rest/v1/): $url');
      } else if (url.endsWith('/rest/v1')) {
        url = url.substring(0, url.length - 8);
        debugPrint('URL DO SUPABASE SANITIZADA (removido /rest/v1): $url');
      }
    }

    debugPrint('ANON KEY EXISTE: ${anonKey != null}');
    if (anonKey != null) {
      debugPrint('COMPRIMENTO DA ANON KEY: ${anonKey.length}');
      debugPrint('ANON KEY COMEÇA COM: ${anonKey.substring(0, math.min(12, anonKey.length))}...');
    }

    if (url == null || anonKey == null) {
      throw Exception('URL ou Anon Key do Supabase não configurados no ficheiro .env');
    }

    await Supabase.initialize(
      url: url,
      // ignore: deprecated_member_use
      anonKey: anonKey,
    );
  }

  // Registar utilizador no Auth e inserir dados adicionais na tabela "utilizadores"
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String nome,
  }) async {
    debugPrint('SUPABASE URL: ${dotenv.env['SUPABASE_URL']}');
    debugPrint('SupabaseService.signUp iniciada para email: $email, nome: $nome');
    debugPrint('AUTH SIGNUP INICIADO');
    try {
      final response = await client.auth.signUp(
        email: email,
        password: password,
      );
      debugPrint('AUTH SIGNUP CONCLUIDO');

      final user = response.user;
      debugPrint('Utilizador auth criado com ID: ${user?.id}');
      if (user != null) {
        debugPrint('ANTES DO INSERT');
        await client.from('utilizadores').insert({
          'id': user.id, // Liga-se diretamente ao auth.users.id
          'nome': nome,
          'email': email,
          'perfil': PerfilUtilizador.jogador.name,
          'equipa_id': null, // Fica inicialmente sem equipa associada
        });
        debugPrint('DEPOIS DO INSERT');
      } else {
        debugPrint('Aviso: Utilizador auth retornado é nulo!');
      }

      return response;
    } catch (e, stackTrace) {
      debugPrint('ERRO SupabaseService.signUp: $e');
      debugPrint('STACKTRACE: $stackTrace');
      rethrow;
    }
  }

  // Autenticar utilizador no Supabase Auth
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Terminar sessão
  Future<void> signOut() async {
    await client.auth.signOut();
  }

  // Obter o utilizador autenticado atual (Auth)
  User? getCurrentUser() {
    return client.auth.currentUser;
  }

  // Obter a sessão ativa
  Session? getCurrentSession() {
    return client.auth.currentSession;
  }

  // Recuperar dados de perfil do utilizador da tabela "utilizadores" no Supabase
  // [RLS ativa] - Policy "auth.uid() = id" garante que o utilizador só consiga aceder ao seu próprio perfil
  Future<Utilizador?> getCurrentUserProfile() async {
    final user = getCurrentUser();
    if (user == null) return null;

    try {
      final data = await client
          .from('utilizadores')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        return Utilizador(
          id: data['id'] as String,
          nome: data['nome'] as String,
          email: data['email'] as String,
          perfil: PerfilUtilizador.values.byName(data['perfil'] as String),
          equipaId: (data['equipa_id'] ?? '') as String,
        );
      }
    } catch (e) {
      debugPrint('Erro ao carregar perfil de utilizador: $e');
    }
    return null;
  }
}
