import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/dilemma_event.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/sponsor.dart';
import '../models/team.dart';
import '../services/feedback_service.dart';
import '../services/game_engine.dart';
import '../services/save_service.dart';
import '../theme/app_theme.dart';
import 'club_screen.dart';
import 'hub_screen.dart';
import 'league_screen.dart';
import 'market_screen.dart';
import 'match_screen.dart';
import 'squad_screen.dart';

class GameShellScreen extends StatefulWidget {
  final CareerState initialState;
  final int slotIndex;

  const GameShellScreen({
    super.key,
    required this.initialState,
    this.slotIndex = 0,
  });

  @override
  State<GameShellScreen> createState() => _GameShellScreenState();
}

class _GameShellScreenState extends State<GameShellScreen> {
  final GameEngine _engine = GameEngine();
  final SaveService _saveService = SaveService();

  late CareerState _state;
  int _tabIndex = 0;

  // Memoização da lista de mercado (evita recalcular em cada rebuild/toque)
  String _marketCacheKey = '';
  List<MarketListing> _cachedMarketListings = const [];

  List<MarketListing> get _marketListings {
    final key =
        '${_state.epoca}_${_state.jornadaAtual}_${_state.userTeamId}_${_state.userTeam.plantel.length}';
    if (_marketCacheKey != key) {
      _marketCacheKey = key;
      _cachedMarketListings = _engine.generateMarketListings(_state);
    }
    return _cachedMarketListings;
  }

  @override
  void initState() {
    super.initState();
    _state = widget.initialState;
  }

  Future<void> _updateState(CareerState next, {String? snackMessage}) async {
    setState(() => _state = next);
    await _saveService.saveCareer(next, slot: widget.slotIndex);
    if (snackMessage != null && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(snackMessage),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    if (next.despedido && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Despedido pela Direção!'),
          content: const Text(
            'A confiança da direção chegou ao limite. Podes começar uma nova carreira e tentar novamente.',
          ),
          actions: [
            FilledButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                await _saveService.deleteCareer(slot: widget.slotIndex);
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                navigator.pop();
              },
              child: const Text('Voltar ao Menu'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _handleExportSave() async {
    final code = _saveService.exportCareerCode(_state);
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Código de backup (DFC2) copiado! Guarda-o nas Notas ou cola noutro dispositivo para importar.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _handleTrain(TrainingIntensity intensity) {
    final (next, msg) = _engine.applyTraining(_state, intensity);
    _updateState(next, snackMessage: msg);
  }

  void _handleDilemma(DilemmaEvent event, DilemmaOption option) {
    final (next, msg) = _engine.applyDilemmaOption(_state, event, option);
    _updateState(next, snackMessage: msg);
  }

  Future<void> _handlePlayMatch() async {
    final fixture = _state.proximoJogoUsuario;
    if (fixture == null) return;

    final updated = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => MatchScreen(state: _state, fixture: fixture),
      ),
    );
    if (updated != null) {
      await _updateState(updated);
    }
  }

  Future<void> _handlePlayCupMatch() async {
    final cup = _state.tacaDistrital;
    if (cup == null || !cup.eliminatoriaPendente) return;

    final inLeague = _state.equipas.any((t) => t.id == cup.opponentTeamId);
    final overrideOpp = inLeague
        ? null
        : Team(
            id: cup.opponentTeamId,
            nome: cup.opponentTeamName,
            sigla: cup.opponentTeamName
                .replaceAll(RegExp(r'[^A-Za-z]'), '')
                .padRight(3, 'X')
                .substring(0, 3)
                .toUpperCase(),
            cidade: _state.associacaoNome,
            corPrimaria: 0xFF1F2937,
            corSecundaria: 0xFFFFFFFF,
            pitchType: cup.faseIndex <= 1
                ? PitchType.sinteticoGasto
                : PitchType.relvaNatural,
            forcaBase: cup.opponentStrength,
            plantel: const [],
          );

    final cupFixture = Fixture(
      jornada: _state.jornadaAtual,
      homeTeamId: cup.isHome ? _state.userTeamId : cup.opponentTeamId,
      awayTeamId: cup.isHome ? cup.opponentTeamId : _state.userTeamId,
    );

    final updated = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => MatchScreen(
          state: _state,
          fixture: cupFixture,
          isCupMatch: true,
          cupStageName: cup.faseNome,
          overrideOpponentTeam: overrideOpp,
        ),
      ),
    );
    if (updated != null) {
      await _updateState(updated);
    }
  }

  Future<void> _handlePlayTacaRegioes() async {
    if (!_state.tacaRegioesPendente) return;
    final oppName = _state.tacaRegioesAdversario ?? 'Seleção Regional';
    final oppTeam = Team(
      id: 'regioes_opp',
      nome: oppName,
      sigla: 'SEL',
      cidade: 'Regional',
      corPrimaria: 0xFF1E3A8A,
      corSecundaria: 0xFFFFFFFF,
      pitchType: PitchType.relvaNatural,
      forcaBase: (_state.userTeam.forcaBase + 4).clamp(60, 82),
      plantel: const [],
    );
    final fx = Fixture(
      jornada: _state.jornadaAtual,
      homeTeamId: _state.userTeamId,
      awayTeamId: oppTeam.id,
    );
    final next = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => MatchScreen(
          state: _state,
          fixture: fx,
          isCupMatch: true,
          cupStageName: 'Taça das Regiões • Seleção ${_state.associacaoNome}',
          overrideOpponentTeam: oppTeam,
        ),
      ),
    );
    if (next != null && mounted) {
      final won = next.carreiraVitorias > _state.carreiraVitorias;
      final regState = _engine.finalizeTacaRegioesMatch(
        state: _state,
        won: won,
        userGoals: won ? 2 : 1,
        oppGoals: won ? 1 : 2,
      );
      _updateState(regState);
    }
  }

  Future<void> _handlePlayTacaPortugal() async {
    if (!_state.tacaPortugalPendente) return;
    final oppName = _state.tacaPortugalAdversario ?? 'Clube da 1.ª Liga';
    final giantTeam = Team(
      id: 'taca_portugal_giant',
      nome: oppName,
      sigla: oppName.substring(0, oppName.length >= 3 ? 3 : oppName.length).toUpperCase(),
      cidade: 'Portugal',
      corPrimaria: 0xFF0F172A,
      corSecundaria: 0xFFFFFFFF,
      pitchType: PitchType.relvaNatural,
      forcaBase: _state.tacaPortugalForca,
    );
    final tpFixture = Fixture(
      jornada: _state.jornadaAtual,
      homeTeamId: _state.userTeamId,
      awayTeamId: giantTeam.id,
    );
    final updated = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => MatchScreen(
          state: _state,
          fixture: tpFixture,
          isTacaPortugal: true,
          cupStageName: 'Taça de Portugal',
          overrideOpponentTeam: giantTeam,
        ),
      ),
    );
    if (updated != null) {
      await _updateState(updated);
    }
  }

  void _handleSignPlayer(MarketListing listing) {
    final (next, msg) = _engine.signPlayer(_state, listing);
    _updateState(next, snackMessage: msg);
  }

  void _handleRenewContract(String playerId) {
    final (next, msg) = _engine.renewContract(_state, playerId);
    _updateState(next, snackMessage: msg);
  }

  void _handleAcceptOffer(PlayerTransferOffer offer) {
    final (next, msg) = _engine.acceptPlayerTransferOffer(_state, offer);
    _updateState(next, snackMessage: msg);
  }

  void _handleAcceptManagerOffer(ManagerJobOffer offer) {
    final (next, msg) = _engine.acceptManagerJobOffer(_state, offer);
    _updateState(next, snackMessage: msg);
    setState(() => _tabIndex = 0);
  }

  void _handleAutoPickBestEleven() {
    final (next, msg) = _engine.autoPickBestEleven(_state);
    _updateState(next, snackMessage: msg);
  }

  void _handleSellPlayer(String playerId) {
    final (next, msg) = _engine.sellPlayer(_state, playerId);
    _updateState(next, snackMessage: msg);
  }

  void _handleNextSeason() {
    final next = _engine.startNextSeason(_state);
    _updateState(
      next,
      snackMessage: 'Bem-vindo à Época ${next.epoca} (${next.divisao})!',
    );
  }

  void _handleBuyItem(String key) {
    final (next, msg) = _engine.buyItem(_state, key);
    _updateState(next, snackMessage: msg);
  }

  void _handleSelectSponsor(Sponsor sp) {
    final next = _engine.selectSponsor(_state, sp);
    _updateState(next, snackMessage: 'Novo patrocinador: ${sp.nome}!');
  }

  void _handleSetPromise(String key) {
    final (next, msg) = _engine.setSeasonPromise(_state, key);
    _updateState(next, snackMessage: msg);
  }

  void _handleChangePreMatchPlan(String plan) {
    _updateState(_state.copyWith(planoPreJogo: plan));
  }

  void _handleSetPreMatchStatement(String statement) {
    final (next, msg) = _engine.setPreMatchStatement(_state, statement);
    _updateState(next, snackMessage: msg);
  }

  void _handleWeeklyAction(String actionId) {
    final (next, msg) = _engine.applyWeeklyAction(_state, actionId);
    _updateState(next, snackMessage: msg);
  }

  Widget _buildActiveTab() {
    switch (_tabIndex) {
      case 0:
        return HubScreen(
          state: _state,
          onTrain: _handleTrain,
          onResolveDilemma: _handleDilemma,
          onPlayMatch: _handlePlayMatch,
          onPlayCupMatch: _handlePlayCupMatch,
          onPlayTacaPortugal: _handlePlayTacaPortugal,
          onAdvanceBye: () => _updateState(
            _engine.advanceByeRound(_state),
            snackMessage: 'Jornada de folga concluída! +15 energia recuperada.',
          ),
          onNextSeason: _handleNextSeason,
          onSetPromise: _handleSetPromise,
          onChangePreMatchPlan: _handleChangePreMatchPlan,
          onSetPreMatchStatement: _handleSetPreMatchStatement,
          onWeeklyAction: _handleWeeklyAction,
          onAutoPickBestEleven: _handleAutoPickBestEleven,
          onOpenMarket: () => setState(() => _tabIndex = 2),
          onScoutOpponent: () {
            final (next, msg) = _engine.scoutNextOpponent(_state);
            _updateState(next, snackMessage: msg);
          },
          onHoldTeamMeeting: (tone) {
            final (next, msg) = _engine.holdTeamMeeting(_state, tone);
            _updateState(next, snackMessage: msg);
          },
          onSetPlayerJob: (jobKey) {
            final (next, msg) = _engine.setPlayerJob(_state, jobKey);
            _updateState(next, snackMessage: msg);
          },
          onResolvePlayerRequest: (action) {
            final (next, msg) = _engine.resolvePlayerRequest(_state, action);
            _updateState(next, snackMessage: msg);
          },
          onPromiseBicho: (tipo) {
            final (next, msg) = _engine.promiseBicho(_state, tipo);
            _updateState(next, snackMessage: msg);
          },
          onOpenSquad: () => setState(() => _tabIndex = 1),
          onRetireToManager: () {
            final (next, msg) = _engine.retirePlayerToManager(_state);
            _updateState(next, snackMessage: msg);
          },
          onPlayPreSeason: () {
            final (next, msg) = _engine.playPreSeasonTournament(_state);
            _updateState(next, snackMessage: msg);
          },
          onPlayTacaRegioes: _handlePlayTacaRegioes,
        );
      case 1:
        return SquadScreen(
          state: _state,
          onChangeFormation: (f) => _updateState(
            _state.copyWith(formacao: f, posicoesTaticas: const {}),
          ),
          onChangeTactic: (t) => _updateState(_state.copyWith(tatica: t)),
          onToggleStarter: (id) {
            final (next, msg) = _engine.toggleStarter(_state, id);
            _updateState(next, snackMessage: msg);
          },
          onMovePlayer: (id, x, y) => _updateState(
            _engine.updatePlayerPitchPosition(_state, id, x, y),
          ),
          onSwapPlayers: (a, b) {
            final (next, msg) = _engine.swapPlayersInSquad(_state, a, b);
            _updateState(next, snackMessage: msg.isEmpty ? null : msg);
          },
          onResetPositions: () => _updateState(
            _state.copyWith(posicoesTaticas: const {}),
            snackMessage:
                'Jogadores alinhados à formação ${_state.formacao.label}.',
          ),
          onAutoPickBestEleven: _handleAutoPickBestEleven,
          onSellPlayer: _handleSellPlayer,
          onSetCaptain: (playerId) {
            final (next, msg) = _engine.setCaptain(_state, playerId);
            _updateState(next, snackMessage: msg);
          },
          onUnlockSkill: (skillKey) {
            final (next, msg) = _engine.unlockPlayerSkill(_state, skillKey);
            _updateState(next, snackMessage: msg);
          },
          onBuyItem: _handleBuyItem,
          onRenewContract: _handleRenewContract,
          onSetAttackPartner: (playerId) {
            final (next, msg) = _engine.setAttackPartner(_state, playerId);
            _updateState(next, snackMessage: msg);
          },
        );
      case 2:
        return MarketScreen(
          state: _state,
          listings: _marketListings,
          onSignPlayer: _handleSignPlayer,
          onRenewContract: _handleRenewContract,
          onAcceptOffer: _handleAcceptOffer,
          onNegotiateOffer: (offer) {
            final (next, msg) = _engine.negotiateTransferOffer(_state, offer);
            _updateState(next, snackMessage: msg);
          },
          onRejectOffer: (offer) {
            final (next, msg) =
                _engine.rejectPlayerTransferOffer(_state, offer);
            _updateState(next, snackMessage: msg);
          },
          onLoanNationalPlayer: () {
            final (next, msg) = _engine.loanNationalPlayer(_state);
            _updateState(next, snackMessage: msg);
          },
          onAcceptManagerOffer: _handleAcceptManagerOffer,
          onRejectManagerOffer: (offer) {
            final (next, msg) = _engine.rejectManagerJobOffer(_state, offer);
            _updateState(next, snackMessage: msg);
          },
        );
      case 3:
        return LeagueScreen(state: _state);
      default:
        return ClubScreen(
          state: _state,
          onSelectSponsor: _handleSelectSponsor,
          onBuyItem: _handleBuyItem,
          onPromoteYouth: () {
            final (next, msg) = _engine.promoteYouthPlayer(_state);
            _updateState(next, snackMessage: msg);
          },
          onSetTicketPrice: (price) {
            final (next, msg) = _engine.setTicketPrice(_state, price);
            _updateState(next, snackMessage: msg);
          },
          onTakeLoan: () {
            final (next, msg) = _engine.takeBankLoan(_state);
            _updateState(next, snackMessage: msg);
          },
          onRepayLoan: () {
            final (next, msg) = _engine.repayBankLoan(_state);
            _updateState(next, snackMessage: msg);
          },
          onTriggerMatchBonus: () {
            final (next, msg) = _engine.triggerMatchBonus(_state);
            _updateState(next, snackMessage: msg);
          },
          onHireStaff: (staffKey) {
            final (next, msg) = _engine.hireStaff(_state, staffKey);
            _updateState(next, snackMessage: msg);
          },
          onRenameStadium: (name) {
            final (next, msg) = _engine.renameStadium(_state, name);
            _updateState(next, snackMessage: msg);
          },
          onUpgradeStands: () {
            final (next, msg) = _engine.upgradeStands(_state);
            _updateState(next, snackMessage: msg);
          },
          onExportSave: _handleExportSave,
          onExitToTitle: () => Navigator.of(context).pop(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.surface,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/icon/logo_light.webp',
                width: 26,
                height: 26,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${_state.managerOrPlayerName} • ${_state.mode.label}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: FeedbackService.enabled
                ? 'Desativar som e vibração'
                : 'Ativar som e vibração',
            onPressed: () {
              setState(() => FeedbackService.enabled = !FeedbackService.enabled);
              FeedbackService.tap();
            },
            icon: Icon(
              FeedbackService.enabled
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
              size: 20,
              color: AppColors.inkSecondary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '€${_state.dinheiro}',
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _buildActiveTab(),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.surface,
          selectedIndex: _tabIndex,
          onDestinationSelected: (i) => setState(() => _tabIndex = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Hub',
            ),
            NavigationDestination(
              icon: Icon(_state.mode == GameMode.treinador
                  ? Icons.groups_outlined
                  : Icons.person_outline),
              selectedIcon: Icon(_state.mode == GameMode.treinador
                  ? Icons.groups
                  : Icons.person),
              label: _state.mode == GameMode.treinador ? 'Plantel' : 'Jogador',
            ),
            const NavigationDestination(
              icon: Icon(Icons.swap_horiz_outlined),
              selectedIcon: Icon(Icons.swap_horiz),
              label: 'Mercado',
            ),
            const NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events),
              label: 'Liga',
            ),
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Clube',
            ),
          ],
        ),
      ),
    );
  }
}
