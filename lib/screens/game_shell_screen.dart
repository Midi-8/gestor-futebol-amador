import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/dilemma_event.dart';
import '../models/game_mode.dart';
import '../models/match_models.dart';
import '../models/sponsor.dart';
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

  const GameShellScreen({super.key, required this.initialState});

  @override
  State<GameShellScreen> createState() => _GameShellScreenState();
}

class _GameShellScreenState extends State<GameShellScreen> {
  final GameEngine _engine = GameEngine();
  final SaveService _saveService = SaveService();

  late CareerState _state;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _state = widget.initialState;
  }

  Future<void> _updateState(CareerState next, {String? snackMessage}) async {
    setState(() => _state = next);
    await _saveService.saveCareer(next);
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
                await _saveService.deleteCareer();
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

  @override
  Widget build(BuildContext context) {
    final screens = [
      HubScreen(
        state: _state,
        onTrain: _handleTrain,
        onResolveDilemma: _handleDilemma,
        onPlayMatch: _handlePlayMatch,
        onPlayCupMatch: _handlePlayCupMatch,
        onAdvanceBye: () => _updateState(
          _engine.advanceByeRound(_state),
          snackMessage: 'Jornada de folga concluída! +15 energia recuperada.',
        ),
        onNextSeason: _handleNextSeason,
        onSetPromise: _handleSetPromise,
        onChangePreMatchPlan: _handleChangePreMatchPlan,
      ),
      SquadScreen(
        state: _state,
        onChangeFormation: (f) => _updateState(_state.copyWith(formacao: f)),
        onChangeTactic: (t) => _updateState(_state.copyWith(tatica: t)),
        onToggleStarter: (id) =>
            _updateState(_engine.toggleStarter(_state, id)),
        onBuyItem: _handleBuyItem,
        onRenewContract: _handleRenewContract,
      ),
      MarketScreen(
        state: _state,
        listings: _engine.generateMarketListings(_state),
        onSignPlayer: _handleSignPlayer,
        onRenewContract: _handleRenewContract,
        onAcceptOffer: _handleAcceptOffer,
      ),
      LeagueScreen(state: _state),
      ClubScreen(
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
        onExitToTitle: () => Navigator.of(context).pop(),
      ),
    ];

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
            const Icon(Icons.sports_soccer, color: AppColors.green, size: 20),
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
          child: screens[_tabIndex],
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
