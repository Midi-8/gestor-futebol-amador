import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/football_association.dart';

class PortugalAfsData {
  static List<FootballAssociation> _associacoes = const [];
  static Map<String, FootballAssociation> _byId = const {};
  static bool _loaded = false;

  static List<FootballAssociation> get associacoes => _associacoes;

  static Future<void> ensureLoaded() async {
    if (_loaded && _associacoes.isNotEmpty) return;
    final raw = await rootBundle.loadString('assets/data/portugal_afs.json');
    loadFromJsonString(raw);
  }

  static void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    _associacoes = decoded.map((afRaw) {
      final af = afRaw as Map<String, dynamic>;
      final afId = af['id'] as String;
      final afNome = af['nome'] as String;
      final afSigla = af['sigla'] as String;
      final afRegiao = af['regiao'] as String;
      final divsRaw = af['divisoes'] as List<dynamic>;

      final divisoes = divsRaw.map((divRaw) {
        final d = divRaw as Map<String, dynamic>;
        final divId = d['id'] as String;
        final divNome = d['nome'] as String;
        final tier = d['tier'] as int;
        final seriesRaw = d['series'] as List<dynamic>;

        final series = seriesRaw.map((sRaw) {
          final s = sRaw as Map<String, dynamic>;
          final sId = s['id'] as String;
          final sNome = s['nome'] as String;
          final clubsRaw = s['clubes'] as List<dynamic>;

          final seen = <String>{};
          final clubes = <ClubTemplate>[];
          for (final item in clubsRaw) {
            final clubName = item is String ? item.trim() : (item['nome'] as String).trim();
            if (clubName.isEmpty) continue;
            final tpl = ClubTemplate.fromName(
              afId: afId,
              nome: clubName,
              tier: tier,
              cidade: afNome.replaceFirst('AF ', ''),
            );
            if (seen.add(tpl.id)) {
              clubes.add(tpl);
            }
          }

          return SeriesTemplate(
            id: sId,
            nome: sNome,
            clubes: clubes,
          );
        }).where((s) => s.clubes.length >= 2).toList();

        return DivisionTemplate(
          id: divId,
          nome: divNome,
          tier: tier,
          series: series,
        );
      }).where((d) => d.series.isNotEmpty).toList();

      return FootballAssociation(
        id: afId,
        nome: afNome,
        sigla: afSigla,
        regiao: afRegiao,
        divisoes: divisoes,
      );
    }).where((a) => a.divisoes.isNotEmpty).toList();

    _byId = {for (final a in _associacoes) a.id: a};
    _loaded = true;
  }

  static FootballAssociation findAssociation(String id) {
    return _byId[id] ?? _associacoes.first;
  }

  static DivisionTemplate findDivision(FootballAssociation af, String divisionId) {
    for (final d in af.divisoes) {
      if (d.id == divisionId) return d;
    }
    return af.divisoes.first;
  }
}
