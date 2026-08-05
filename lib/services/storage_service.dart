import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/jogador.dart';
import '../models/presenca.dart';
import '../models/convocatoria.dart';
import '../models/estatisticas_jogador.dart';
import '../models/clube.dart';
import '../models/equipa.dart';
import '../models/utilizador.dart';

class StorageService {
  static const String _keyJogadores = 'gestor_futebol_jogadores';
  static const String _keyPresencas = 'gestor_futebol_presencas';
  static const String _keyConvocatorias = 'gestor_futebol_convocatorias';
  static const String _keyEstatisticas = 'gestor_futebol_estatisticas';
  
  // [Futura integração Supabase] - Chaves locais para cache offline do SharedPreferences
  static const String _keyClubes = 'gestor_futebol_clubes';
  static const String _keyEquipas = 'gestor_futebol_equipas';
  static const String _keyUtilizadores = 'gestor_futebol_utilizadores';

  // Salvar lista de Jogadores
  Future<bool> saveJogadores(List<Jogador> jogadores) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(jogadores.map((j) => j.toJson()).toList());
      return await prefs.setString(_keyJogadores, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar jogadores no dispositivo: $e');
      return false;
    }
  }

  // Carregar lista de Jogadores
  Future<List<Jogador>?> loadJogadores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyJogadores);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Jogador.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar jogadores do dispositivo: $e');
      return null;
    }
  }

  // Salvar lista de Presenças
  Future<bool> savePresencas(List<Presenca> presencas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(presencas.map((p) => p.toJson()).toList());
      return await prefs.setString(_keyPresencas, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar presenças no dispositivo: $e');
      return false;
    }
  }

  // Carregar lista de Presenças
  Future<List<Presenca>?> loadPresencas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyPresencas);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Presenca.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar presenças do dispositivo: $e');
      return null;
    }
  }

  // Salvar lista de Convocatórias
  Future<bool> saveConvocatorias(List<Convocatoria> convocatorias) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(convocatorias.map((c) => c.toJson()).toList());
      return await prefs.setString(_keyConvocatorias, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar convocatórias no dispositivo: $e');
      return false;
    }
  }

  // Carregar lista de Convocatórias
  Future<List<Convocatoria>?> loadConvocatorias() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyConvocatorias);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Convocatoria.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar convocatórias do dispositivo: $e');
      return null;
    }
  }

  // Salvar lista de Estatísticas dos Jogadores
  Future<bool> saveEstatisticas(List<EstatisticasJogador> estatisticas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(estatisticas.map((e) => e.toJson()).toList());
      return await prefs.setString(_keyEstatisticas, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar estatísticas no dispositivo: $e');
      return false;
    }
  }

  // Carregar lista de Estatísticas dos Jogadores
  Future<List<EstatisticasJogador>?> loadEstatisticas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyEstatisticas);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => EstatisticasJogador.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar estatísticas do dispositivo: $e');
      return null;
    }
  }

  // ==========================================
  // NOVOS MÉTODOS DE PERSISTÊNCIA (ARQUITETURA)
  // ==========================================

  // Salvar lista de Clubes
  // [Futura integração Supabase] - Será substituído por insert/upsert na tabela "clubes"
  Future<bool> saveClubes(List<Clube> clubes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(clubes.map((c) => c.toJson()).toList());
      return await prefs.setString(_keyClubes, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar clubes: $e');
      return false;
    }
  }

  // Carregar lista de Clubes
  // [Futura integração Supabase] - Será substituído por select da tabela "clubes"
  Future<List<Clube>?> loadClubes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyClubes);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Clube.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar clubes: $e');
      return null;
    }
  }

  // Salvar lista de Equipas
  // [Futura integração Supabase] - Será substituído por insert/upsert na tabela "equipas"
  Future<bool> saveEquipas(List<Equipa> equipas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(equipas.map((e) => e.toJson()).toList());
      return await prefs.setString(_keyEquipas, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar equipas: $e');
      return false;
    }
  }

  // Carregar lista de Equipas
  // [Futura integração Supabase] - Será substituído por select da tabela "equipas"
  Future<List<Equipa>?> loadEquipas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyEquipas);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Equipa.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar equipas: $e');
      return null;
    }
  }

  // Salvar lista de Utilizadores
  // [Futura integração Supabase] - Será substituído por insert/upsert na tabela "utilizadores" / "profiles"
  Future<bool> saveUtilizadores(List<Utilizador> utilizadores) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(utilizadores.map((u) => u.toJson()).toList());
      return await prefs.setString(_keyUtilizadores, jsonString);
    } catch (e) {
      debugPrint('Erro ao guardar utilizadores: $e');
      return false;
    }
  }

  // Carregar lista de Utilizadores
  // [Futura integração Supabase] - Será substituído por select da tabela "utilizadores" / "profiles"
  Future<List<Utilizador>?> loadUtilizadores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_keyUtilizadores);
      if (jsonString == null || jsonString.isEmpty) return null;
      final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
      return decoded.map((item) => Utilizador.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Erro ao carregar utilizadores: $e');
      return null;
    }
  }
}
