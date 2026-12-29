import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/game_mode.dart';

class RealPlayerEntry {
  final String nome;
  final PlayerPosition posicao;
  final int? idade;
  final int? numero;

  const RealPlayerEntry({
    required this.nome,
    required this.posicao,
    this.idade,
    this.numero,
  });

  factory RealPlayerEntry.fromJson(Map<String, dynamic> json) {
    final rawPos = (json['pos'] as String? ?? 'med').toLowerCase();
    PlayerPosition pos;
    switch (rawPos) {
      case 'gr':
        pos = PlayerPosition.gr;
        break;
      case 'def':
        pos = PlayerPosition.def;
        break;
      case 'ava':
        pos = PlayerPosition.ava;
        break;
      default:
        pos = PlayerPosition.med;
    }
    return RealPlayerEntry(
      nome: (json['nome'] as String).trim(),
      posicao: pos,
      idade: json['idade'] as int?,
      numero: json['numero'] as int?,
    );
  }
}

class ClubSquadsData {
  static Map<String, List<RealPlayerEntry>> _squads = const {};
  static bool _loaded = false;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString('assets/data/club_squads.json');
      loadFromJsonString(raw);
    } catch (_) {
      _squads = const {};
      _loaded = true;
    }
  }

  static void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final result = <String, List<RealPlayerEntry>>{};
    for (final entry in decoded.entries) {
      final list = (entry.value as List<dynamic>)
          .map((e) => RealPlayerEntry.fromJson(e as Map<String, dynamic>))
          .where((p) => p.nome.isNotEmpty)
          .toList();
      if (list.isNotEmpty) {
        result[entry.key] = list;
      }
    }
    _squads = result;
    _loaded = true;
  }

  static bool hasRealSquad(String clubId) => _squads.containsKey(clubId);

  static List<RealPlayerEntry>? getRealSquad(String clubId) => _squads[clubId];

  static int get realClubsCount => _squads.length;
}
