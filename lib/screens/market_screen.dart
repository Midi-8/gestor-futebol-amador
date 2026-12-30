import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/cup_and_transfers.dart';
import '../models/game_mode.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';

class MarketScreen extends StatelessWidget {
  final CareerState state;
  final List<MarketListing> listings;
  final ValueChanged<MarketListing> onSignPlayer;
  final ValueChanged<String> onRenewContract;
  final ValueChanged<PlayerTransferOffer> onAcceptOffer;
  final ValueChanged<PlayerTransferOffer> onNegotiateOffer;
  final ValueChanged<PlayerTransferOffer> onRejectOffer;
  final VoidCallback onLoanNationalPlayer;
  final ValueChanged<ManagerJobOffer> onAcceptManagerOffer;
  final ValueChanged<ManagerJobOffer> onRejectManagerOffer;

  const MarketScreen({
    super.key,
    required this.state,
    required this.listings,
    required this.onSignPlayer,
    required this.onRenewContract,
    required this.onAcceptOffer,
    required this.onNegotiateOffer,
    required this.onRejectOffer,
    required this.onLoanNationalPlayer,
    required this.onAcceptManagerOffer,
    required this.onRejectManagerOffer,
  });

  @override
  Widget build(BuildContext context) {
    if (state.mode == GameMode.jogador) {
      final offers = state.propostasTransferencia;
      final userP = state.userPlayer;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Propostas & Contrato',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          if (userP != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined, color: AppColors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contrato Atual • ${state.userTeam.nome}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          'Contrato: 1 época (distrital) • €${userP.salarioJogo}/mês',
                          style: const TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => onRenewContract(userP.id),
                    child: const Text('Renovar'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Propostas de Outros Clubes',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (offers.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Sem propostas de momento. Continua a brilhar nos jogos para atrair clubes da tua Associação!',
                style: TextStyle(color: AppColors.inkSecondary, fontSize: 13),
              ),
            )
          else
            ...offers.map((o) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.green),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.toTeamName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${o.divisaoNome} • Prémio €${o.premioAssinatura} • €${o.salarioPorJogo}/mês',
                      style: const TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => onRejectOffer(o),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.red,
                              side: const BorderSide(color: AppColors.red),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: const Text(
                              'Recusar',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => onNegotiateOffer(o),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: const Text(
                              'Negociar +20%',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => onAcceptOffer(o),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: const Text(
                              'Aceitar',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      );
    }

    // Modo Treinador: Jogadores Livres + Jogadores da AF
    final freeAgents = listings.where((l) => l.isFreeAgent).toList();
    final clubTargets = listings.where((l) => !l.isFreeAgent).toList();
    final windowOpen = GameEngine.isRegistrationWindowOpen(state);
    final deadlineRound = GameEngine.registrationDeadlineRound(state);
    final monthLabel = GameEngine.currentSeasonMonth(state);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: windowOpen ? AppColors.surface : AppColors.ink,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: windowOpen ? AppColors.border : AppColors.amber,
              width: windowOpen ? 1 : 1.4,
            ),
          ),
          child: Row(
            children: [
              Icon(
                windowOpen ? Icons.calendar_month : Icons.lock_clock,
                size: 18,
                color: windowOpen ? AppColors.green : AppColors.amber,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  windowOpen
                      ? '$monthLabel • Inscrições abertas até 31 de Janeiro (Jornada $deadlineRound).'
                      : '$monthLabel • Inscrições encerradas desde 31 de Janeiro (J$deadlineRound). Não é possível inscrever reforços até à próxima época.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: windowOpen ? AppColors.inkSecondary : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            const Text(
              'Mercado Distrital',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: windowOpen ? onLoanNationalPlayer : null,
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.swap_horiz, size: 15),
              label: const Text(
                'Empréstimo (€220)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Saldo: €${state.dinheiro}',
              style: const TextStyle(
                color: AppColors.green,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (GameEngine().isDeadlineDay(state)) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.amberSoft.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.amber, width: 1.3),
            ),
            child: const Row(
              children: [
                Icon(Icons.timer, color: AppColors.amber, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'FECHO DE MERCADO (DEADLINE DAY)! Estrela em saldo relâmpago (-35%) disponível hoje!',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (state.propostasTreinador.isNotEmpty) ...[
          const Text(
            'Convites de Outros Clubes (Carreira)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          ...state.propostasTreinador.map((o) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.greenTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.green, width: 1.3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.toTeamName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${o.divisaoNome} • Orçamento inicial €${o.orcamentoInicial}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => onRejectManagerOffer(o),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.red,
                            side: const BorderSide(color: AppColors.red),
                          ),
                          child: const Text(
                            'RECUSAR',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => onAcceptManagerOffer(o),
                          child: const Text(
                            'ASSUMIR COMANDO',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
        const Text(
          'Jogadores Livres',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        ...freeAgents.map((l) => _ListingTile(
              listing: l,
              canAfford: state.dinheiro >= l.preco,
              onSign: () => onSignPlayer(l),
            )),
        const SizedBox(height: 16),
        Text(
          'Clubes da ${state.associacaoNome}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        ...clubTargets.map((l) => _ListingTile(
              listing: l,
              canAfford: state.dinheiro >= l.preco,
              onSign: () => onSignPlayer(l),
            )),
      ],
    );
  }
}

class _ListingTile extends StatelessWidget {
  final MarketListing listing;
  final bool canAfford;
  final VoidCallback onSign;

  const _ListingTile({
    required this.listing,
    required this.canAfford,
    required this.onSign,
  });

  @override
  Widget build(BuildContext context) {
    final p = listing.player;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.greenSoft,
          child: Text(
            p.posicao.shortLabel,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.green,
            ),
          ),
        ),
        title: Text(
          '${p.nome} (OVR ${p.overall})',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: AppColors.ink,
          ),
        ),
        subtitle: Text(
          '${listing.fromTeamName} • ${p.idade} anos',
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
        ),
        trailing: FilledButton(
          onPressed: canAfford ? onSign : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Text(
            '€${listing.preco}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
