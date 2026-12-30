import 'game_mode.dart';

class ClubTemplate {
  final String id;
  final String nome;
  final String sigla;
  final String cidade;
  final int corPrimaria;
  final int corSecundaria;
  final PitchType pitchType;
  final int forcaBase;

  const ClubTemplate({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.cidade,
    required this.corPrimaria,
    required this.corSecundaria,
    required this.pitchType,
    required this.forcaBase,
  });

  static const List<int> _palette = [
    0xFF15803D,
    0xFF1D4ED8,
    0xFFB91C1C,
    0xFFD97706,
    0xFF047857,
    0xFF0284C7,
    0xFF7C3AED,
    0xFFDC2626,
    0xFF1E3A8A,
    0xFF0F766E,
    0xFF111827,
    0xFF4338CA,
  ];

  static String _slug(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[áàâã]'), 'a')
        .replaceAll(RegExp(r'[éèê]'), 'e')
        .replaceAll(RegExp(r'[íìî]'), 'i')
        .replaceAll(RegExp(r'[óòôõ]'), 'o')
        .replaceAll(RegExp(r'[úùû]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String _makeSigla(String nome) {
    final cleaned = nome
        .replaceAll(RegExp(r'\b(FC|SC|CD|GD|AD|UD|CF|AC|CR|CC|CA|AR|SL|SU|GDRC|CCD|ADC|CCR|UFC|UF|ID|SG|GS|SF|CSD|CU|ARC|CDR|GDU|AA|UR|OS)\b', caseSensitive: false), '')
        .trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      return nome.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase().padRight(3, 'X').substring(0, 3);
    }
    if (parts.length == 1) {
      final w = parts.first.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
      return w.toUpperCase().padRight(3, 'X').substring(0, 3);
    }
    final letters = parts.take(3).map((p) => p[0]).join().toUpperCase();
    return letters.padRight(3, 'X').substring(0, 3);
  }

  factory ClubTemplate.fromName({
    required String afId,
    required String nome,
    required int tier,
    String? cidade,
  }) {
    final hash = nome.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7FFFFFFF);
    final c1 = _palette[hash % _palette.length];
    final c2 = c1 == 0xFFD97706 ? 0xFF111827 : 0xFFFFFFFF;
    final baseOvr = (74 - ((tier - 1) * 6) + ((hash % 7) - 3)).clamp(48, 76);

    PitchType pitch;
    if (tier == 1) {
      pitch = hash % 4 == 0
          ? PitchType.relvaNatural
          : (hash % 4 == 1 ? PitchType.relvaEncharcada : PitchType.sintetico);
    } else if (tier == 2) {
      pitch = hash % 4 == 0
          ? PitchType.sinteticoGasto
          : (hash % 5 == 0 ? PitchType.relvaNatural : PitchType.sintetico);
    } else {
      final r = hash % 5;
      if (r == 0) {
        pitch = PitchType.peladoLama;
      } else if (r == 1 || r == 2) {
        pitch = PitchType.pelado;
      } else if (r == 3) {
        pitch = PitchType.sinteticoGasto;
      } else {
        pitch = PitchType.sintetico;
      }
    }

    return ClubTemplate(
      id: '${afId}_${_slug(nome)}',
      nome: nome,
      sigla: _makeSigla(nome),
      cidade: cidade ?? afId.replaceFirst('af_', '').replaceAll('_', ' ').toUpperCase(),
      corPrimaria: c1,
      corSecundaria: c2,
      pitchType: pitch,
      forcaBase: baseOvr,
    );
  }
}

class SeriesTemplate {
  final String id;
  final String nome;
  final List<ClubTemplate> clubes;

  const SeriesTemplate({
    required this.id,
    required this.nome,
    required this.clubes,
  });
}

class DivisionTemplate {
  final String id;
  final String nome;
  final int tier; // 1 = topo distrital
  final List<SeriesTemplate> series;

  const DivisionTemplate({
    required this.id,
    required this.nome,
    required this.tier,
    required this.series,
  });

  bool get hasMultipleSeries => series.length > 1;

  List<ClubTemplate> get clubes => series.expand((s) => s.clubes).toList();

  SeriesTemplate findSeries(String? seriesId) {
    if (seriesId != null) {
      for (final s in series) {
        if (s.id == seriesId) return s;
      }
    }
    return series.first;
  }
}

class FootballAssociation {
  final String id;
  final String nome;
  final String sigla;
  final String regiao;
  final List<DivisionTemplate> divisoes;

  const FootballAssociation({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.regiao,
    required this.divisoes,
  });

  int get totalClubes => divisoes.fold<int>(
      0, (sum, d) => sum + d.series.fold<int>(0, (s2, sr) => s2 + sr.clubes.length));
}
