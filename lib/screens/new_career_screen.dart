import 'package:flutter/material.dart';
import '../data/club_squads_data.dart';
import '../data/distrital_data.dart';
import '../data/portugal_afs_data.dart';
import '../models/football_association.dart';
import '../models/game_mode.dart';
import '../models/player.dart';
import '../models/team.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';

class NewCareerScreen extends StatefulWidget {
  final GameMode? initialMode;
  final int onboardingBonusRep;
  final String? onboardingHeadline;

  const NewCareerScreen({
    super.key,
    this.initialMode,
    this.onboardingBonusRep = 0,
    this.onboardingHeadline,
  });

  @override
  State<NewCareerScreen> createState() => _NewCareerScreenState();
}

class _NewCareerScreenState extends State<NewCareerScreen> {
  static const int _previewSeed = 77;

  final TextEditingController _nameController =
      TextEditingController(text: 'Mister Miguel');
  final TextEditingController _clubSearchController = TextEditingController();

  GameMode _mode = GameMode.treinador;
  String _selectedRegion = 'Todas';
  late FootballAssociation _selectedAf;
  late DivisionTemplate _selectedDivision;
  late SeriesTemplate _selectedSeries;
  late List<Team> _previewTeams;
  late String _selectedClubId;

  bool _createCustomPlayer = true;
  PlayerPosition _position = PlayerPosition.ava;
  String? _selectedExistingPlayerId;
  String _clubSearch = '';

  static const List<String> _regions = [
    'Todas',
    'Norte',
    'Centro',
    'Lisboa e Sul',
    'Ilhas',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialMode != null) {
      _mode = widget.initialMode!;
      if (_mode == GameMode.jogador) {
        _nameController.text = 'Miguel Silva';
      }
    }
    _selectedAf = PortugalAfsData.associacoes.first;
    _selectedDivision = _selectedAf.divisoes.first;
    _selectedSeries = _selectedDivision.series.first;
    _rebuildPreviewTeams();
  }

  void _rebuildPreviewTeams() {
    _previewTeams = DistritalData.createTeamsFromSeries(
      _selectedSeries,
      seed: _previewSeed,
    );
    _selectedClubId = _previewTeams.first.id;
    _selectedExistingPlayerId = _previewTeams.first.plantel
        .firstWhere((p) => p.posicao != PlayerPosition.gr)
        .id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clubSearchController.dispose();
    super.dispose();
  }

  Team get _selectedClub =>
      _previewTeams.firstWhere((c) => c.id == _selectedClubId);

  List<FootballAssociation> get _filteredAfs {
    if (_selectedRegion == 'Todas') return PortugalAfsData.associacoes;
    return PortugalAfsData.associacoes
        .where((a) => a.regiao == _selectedRegion)
        .toList();
  }

  List<Team> get _filteredClubs {
    final q = _clubSearch.trim().toLowerCase();
    if (q.isEmpty) return _previewTeams;
    return _previewTeams.where((t) {
      return t.nome.toLowerCase().contains(q) ||
          t.cidade.toLowerCase().contains(q) ||
          t.sigla.toLowerCase().contains(q);
    }).toList();
  }

  void _selectAssociation(FootballAssociation af) {
    setState(() {
      _selectedAf = af;
      _selectedDivision = af.divisoes.first;
      _selectedSeries = _selectedDivision.series.first;
      _clubSearch = '';
      _clubSearchController.clear();
      _rebuildPreviewTeams();
    });
  }

  void _selectDivision(DivisionTemplate div) {
    setState(() {
      _selectedDivision = div;
      _selectedSeries = div.series.first;
      _clubSearch = '';
      _clubSearchController.clear();
      _rebuildPreviewTeams();
    });
  }

  void _selectSeries(SeriesTemplate series) {
    setState(() {
      _selectedSeries = series;
      _clubSearch = '';
      _clubSearchController.clear();
      _rebuildPreviewTeams();
    });
  }

  void _startCareer() {
    final name = _nameController.text.trim().isEmpty
        ? (_mode == GameMode.treinador ? 'Mister Distrital' : 'Craque da Vila')
        : _nameController.text.trim();

    final engine = GameEngine();
    var career = engine.createNewCareer(
      mode: _mode,
      name: name,
      associacaoId: _selectedAf.id,
      divisaoId: _selectedDivision.id,
      serieId: _selectedSeries.id,
      selectedTeamId: _selectedClubId,
      playerPosition: _mode == GameMode.jogador ? _position : null,
      existingPlayerId:
          (_mode == GameMode.jogador && !_createCustomPlayer)
              ? _selectedExistingPlayerId
              : null,
      previewSeed: _previewSeed,
    );

    if (widget.onboardingBonusRep > 0 || widget.onboardingHeadline != null) {
      career = career.copyWith(
        reputacao: career.reputacao + widget.onboardingBonusRep,
        manchetes: widget.onboardingHeadline != null
            ? [widget.onboardingHeadline!, ...career.manchetes.take(7)]
            : career.manchetes,
      );
    }

    Navigator.of(context).pop(career);
  }

  @override
  Widget build(BuildContext context) {
    final clubsToShow = _filteredClubs;
    final seriesLabel = _selectedDivision.hasMultipleSeries
        ? ' • ${_selectedSeries.nome}'
        : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Carreira Distrital'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Papel
              const Text(
                '1. Escolhe o teu papel',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Row(
                children: GameMode.values.map((m) {
                  final selected = _mode == m;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: m == GameMode.treinador ? 8 : 0,
                      ),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _mode = m;
                            if (_nameController.text == 'Mister Miguel' &&
                                m == GameMode.jogador) {
                              _nameController.text = 'Miguel Silva';
                            } else if (_nameController.text == 'Miguel Silva' &&
                                m == GameMode.treinador) {
                              _nameController.text = 'Mister Miguel';
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.greenTint
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.green
                                  : AppColors.border,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                m == GameMode.treinador
                                    ? Icons.assignment_ind
                                    : Icons.directions_run,
                                color: selected
                                    ? AppColors.green
                                    : AppColors.inkSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                m.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m == GameMode.treinador
                                    ? 'Geres clube, tática e finanças'
                                    : 'Crias/escolhes jogador e brilhas',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // 2. Identidade
              const Text(
                '2. Identidade',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              if (_mode == GameMode.jogador) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Criar Jogador')),
                    ButtonSegment(
                      value: false,
                      label: Text('Escolher do Plantel'),
                    ),
                  ],
                  selected: {_createCustomPlayer},
                  onSelectionChanged: (v) {
                    setState(() {
                      _createCustomPlayer = v.first;
                      if (!_createCustomPlayer) {
                        _selectedExistingPlayerId = _selectedClub.plantel
                            .firstWhere((p) => p.posicao != PlayerPosition.gr)
                            .id;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (_mode == GameMode.treinador || _createCustomPlayer) ...[
                TextField(
                  controller: _nameController,
                  maxLength: 28,
                  decoration: InputDecoration(
                    counterText: '',
                    labelText: _mode == GameMode.treinador
                        ? 'Nome do Treinador'
                        : 'Nome do Jogador',
                  ),
                ),
              ],
              if (_mode == GameMode.jogador && _createCustomPlayer) ...[
                const SizedBox(height: 12),
                const Text(
                  'Posição em campo',
                  style: TextStyle(fontSize: 13, color: AppColors.inkSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    PlayerPosition.ava,
                    PlayerPosition.med,
                    PlayerPosition.def,
                  ].map((pos) {
                    return ChoiceChip(
                      label: Text(pos.label),
                      selected: _position == pos,
                      onSelected: (_) => setState(() => _position = pos),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 22),

              // 3. Associação de Futebol (22 AFs)
              Row(
                children: [
                  const Text(
                    '3. Associação de Futebol',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    '${PortugalAfsData.associacoes.length} AFs',
                    style: const TextStyle(
                      color: AppColors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _regions.map((reg) {
                    final active = _selectedRegion == reg;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(reg),
                        selected: active,
                        onSelected: (_) {
                          setState(() {
                            _selectedRegion = reg;
                            final list = _filteredAfs;
                            if (!list.any((a) => a.id == _selectedAf.id)) {
                              _selectAssociation(list.first);
                            }
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedAf.id,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.location_on_outlined,
                      color: AppColors.green),
                ),
                items: _filteredAfs.map((af) {
                  return DropdownMenuItem(
                    value: af.id,
                    child: Text(
                      '${af.nome} (${af.divisoes.length} div. • ${af.totalClubes} clubes)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id == null) return;
                  _selectAssociation(PortugalAfsData.findAssociation(id));
                },
              ),
              const SizedBox(height: 20),

              // 4. Divisão da AF escolhida
              Text(
                '4. Divisão (${_selectedAf.nome})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedAf.divisoes.map((div) {
                  final selected = div.id == _selectedDivision.id;
                  return ChoiceChip(
                    label: Text('${div.nome} (${div.clubes.length})'),
                    selected: selected,
                    onSelected: (_) => _selectDivision(div),
                  );
                }).toList(),
              ),

              // Série (se a divisão tiver múltiplas séries)
              if (_selectedDivision.hasMultipleSeries) ...[
                const SizedBox(height: 16),
                const Text(
                  'Série / Zona',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selectedDivision.series.map((s) {
                    final selected = s.id == _selectedSeries.id;
                    return ChoiceChip(
                      label: Text('${s.nome} (${s.clubes.length})'),
                      selected: selected,
                      onSelected: (_) => _selectSeries(s),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),

              // 5. Clube da Divisão / Série
              Text(
                '5. Clube (${_selectedDivision.nome}$seriesLabel)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _clubSearchController,
                maxLength: 40,
                onChanged: (v) => setState(() => _clubSearch = v),
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: 'Pesquisar clube...',
                  prefixIcon: Icon(Icons.search, size: 20),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              if (clubsToShow.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Nenhum clube encontrado nesta série.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.inkMuted),
                  ),
                )
              else
                ...clubsToShow.map((club) {
                  final selected = club.id == _selectedClubId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedClubId = club.id;
                          if (!_createCustomPlayer) {
                            _selectedExistingPlayerId = club.plantel
                                .firstWhere(
                                    (p) => p.posicao != PlayerPosition.gr)
                                .id;
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.greenTint
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.green
                                : AppColors.border,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Color(club.corPrimaria),
                              child: Text(
                                club.sigla,
                                style: TextStyle(
                                  color: Color(club.corSecundaria),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    club.nome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  Text(
                                    ClubSquadsData.hasRealSquad(club.id)
                                        ? '${club.pitchType.label} • Plantel Real'
                                        : club.pitchType.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ClubSquadsData.hasRealSquad(club.id)
                                          ? AppColors.green
                                          : AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text('OVR ${club.forcaBase}'),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

              // 6. Jogador do Plantel (se escolhido)
              if (_mode == GameMode.jogador && !_createCustomPlayer) ...[
                const SizedBox(height: 14),
                const Text(
                  '6. Escolhe o jogador do plantel',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedExistingPlayerId,
                  dropdownColor: AppColors.surface,
                  decoration: const InputDecoration(),
                  items: _selectedClub.plantel
                      .where((p) => p.posicao != PlayerPosition.gr)
                      .map((Player p) {
                    return DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        '${p.nome} (${p.posicao.shortLabel} • OVR ${p.overall})',
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedExistingPlayerId = v;
                      final chosen = _selectedClub.plantel
                          .firstWhere((p) => p.id == v);
                      _nameController.text = chosen.nome;
                    });
                  },
                ),
              ],
              const SizedBox(height: 24),

              // Resumo e botão começar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Resumo: ${_selectedAf.nome} → ${_selectedDivision.nome}$seriesLabel → ${_selectedClub.nome}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.inkSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _startCareer,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.sports_soccer),
                  label: const Text(
                    'COMEÇAR ÉPOCA',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
