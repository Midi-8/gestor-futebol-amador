import 'package:flutter/material.dart';
import '../data/distrital_data.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/sponsor.dart';
import '../theme/app_theme.dart';

class ClubScreen extends StatelessWidget {
  final CareerState state;
  final ValueChanged<Sponsor> onSelectSponsor;
  final ValueChanged<String> onBuyItem;
  final VoidCallback onPromoteYouth;
  final ValueChanged<int> onSetTicketPrice;
  final VoidCallback onTakeLoan;
  final VoidCallback onRepayLoan;
  final VoidCallback onTriggerMatchBonus;
  final VoidCallback onExitToTitle;

  const ClubScreen({
    super.key,
    required this.state,
    required this.onSelectSponsor,
    required this.onBuyItem,
    required this.onPromoteYouth,
    required this.onSetTicketPrice,
    required this.onTakeLoan,
    required this.onRepayLoan,
    required this.onTriggerMatchBonus,
    required this.onExitToTitle,
  });

  @override
  Widget build(BuildContext context) {
    final team = state.userTeam;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Cartão Financeiro
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.greenSoft,
                child: Icon(
                  Icons.account_balance_wallet,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.mode == GameMode.treinador
                          ? 'Cofre do Clube'
                          : 'Saldo Pessoal',
                      style: const TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '€${state.dinheiro}',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Campo Atual',
                    style: TextStyle(color: AppColors.inkMuted, fontSize: 11),
                  ),
                  Text(
                    team.pitchType.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Gestão Financeira (Bilheteira, Empréstimo Bancário e Prémio de Jogo)
        const Text(
          'Gestão Financeira',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        if (state.mode == GameMode.treinador) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preço dos Bilhetes (Jogos em Casa)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '€3 enche a bancada (+adeptos) • €5 equilibrado • €8 rende mais mas irrita adeptos',
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
                ),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 3, label: Text('€3 Popular')),
                    ButtonSegment(value: 5, label: Text('€5 Normal')),
                    ButtonSegment(value: 8, label: Text('€8 Caro')),
                  ],
                  selected: {state.precoBilhete},
                  onSelectionChanged: (v) => onSetTicketPrice(v.first),
                ),
              ],
            ),
          ),
          _ClubActionCard(
            icon: Icons.payments_outlined,
            title: 'Prémio de Jogo ao Plantel',
            subtitle: state.premioJogoAtivo
                ? 'Já prometido para a próxima jornada (+4 força)'
                : 'Promete bicho de jogo: +4 força e +8 Balneário (-€250)',
            buttonText: state.premioJogoAtivo ? 'ATIVO' : '€250',
            disabled: state.premioJogoAtivo,
            onTap: onTriggerMatchBonus,
          ),
        ],
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: state.dividaBanco > 0
                ? AppColors.amberSoft.withValues(alpha: 0.35)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: state.dividaBanco > 0 ? AppColors.amber : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.account_balance,
                color: state.dividaBanco > 0 ? AppColors.amber : AppColors.ink,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.dividaBanco > 0
                          ? 'Dívida Bancária: €${state.dividaBanco}'
                          : 'Banco Local (Empréstimo)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      state.dividaBanco > 0
                          ? 'Prestação automática de €${state.prestacaoJornada}/jornada'
                          : 'Recebe +€1500 imediatos (pagas €180/jornada, total €1800)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (state.dividaBanco > 0)
                OutlinedButton(
                  onPressed: onRepayLoan,
                  child: const Text('Liquidar'),
                )
              else
                FilledButton(
                  onPressed: onTakeLoan,
                  child: const Text('+€1500'),
                ),
            ],
          ),
        ),

        // Investimentos
        const Text(
          'Investimentos & Infraestruturas',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        _ClubActionCard(
          icon: Icons.medical_services,
          title: 'Fisioterapia / Recuperação',
          subtitle: 'Recupera energia do plantel e reduz lesões (-€180)',
          buttonText: '€180',
          onTap: () => onBuyItem('fisio'),
        ),
        if (state.mode == GameMode.treinador) ...[
          _ClubActionCard(
            icon: Icons.grass,
            title: 'Melhorar Relvado (Nível ${state.nivelRelvado}/3)',
            subtitle: 'Evolui de Pelado -> Sintético -> Relva Natural (-€1200)',
            buttonText: state.nivelRelvado >= 3 ? 'MAX' : '€1200',
            disabled: state.nivelRelvado >= 3,
            onTap: () => onBuyItem('relvado'),
          ),
          _ClubActionCard(
            icon: Icons.local_cafe_outlined,
            title: 'Bar / Sede do Clube (Nível ${state.nivelBar}/3)',
            subtitle: 'Gera +€120 (N2) ou +€260 (N3) em cada jogo em casa (-€700)',
            buttonText: state.nivelBar >= 3 ? 'MAX' : '€700',
            disabled: state.nivelBar >= 3,
            onTap: () => onBuyItem('bar_clube'),
          ),
          _ClubActionCard(
            icon: Icons.apartment_outlined,
            title: 'Centro de Formação (Nível ${state.nivelAcademia}/3)',
            subtitle: 'Aumenta a qualidade (OVR) dos jovens promovidos (-€850)',
            buttonText: state.nivelAcademia >= 3 ? 'MAX' : '€850',
            disabled: state.nivelAcademia >= 3,
            onTap: () => onBuyItem('academia_infra'),
          ),
          _ClubActionCard(
            icon: Icons.school_outlined,
            title: 'Academia: Promover Jovem (17-18 anos)',
            subtitle: state.jovemPromovidoEstaEpoca
                ? 'Já promoveste um jovem esta época'
                : 'Sobe um talento da formação para os seniores (-€150)',
            buttonText: state.jovemPromovidoEstaEpoca ? 'FEITO' : '€150',
            disabled: state.jovemPromovidoEstaEpoca,
            onTap: onPromoteYouth,
          ),
        ] else ...[
          _ClubActionCard(
            icon: Icons.work_outline,
            title: 'Agente Desportivo (Nível ${state.nivelAgente}/3)',
            subtitle: '+€40 extra por jogo por nível e +5 Reputação (-€550)',
            buttonText: state.nivelAgente >= 3 ? 'MAX' : '€550',
            disabled: state.nivelAgente >= 3,
            onTap: () => onBuyItem('agente'),
          ),
          _ClubActionCard(
            icon: Icons.store_outlined,
            title: 'Investir no Café da Vila (Negócio)',
            subtitle: state.bensPessoais.contains('cafe_vila')
                ? 'Ativo! A render +€75 passivos por jornada'
                : 'Rendimento passivo de +€75 em todas as jornadas (-€1600)',
            buttonText: state.bensPessoais.contains('cafe_vila') ? 'ATIVO' : '€1600',
            disabled: state.bensPessoais.contains('cafe_vila'),
            onTap: () => onBuyItem('cafe_vila'),
          ),
          _ClubActionCard(
            icon: Icons.directions_car_outlined,
            title: 'Comprar Carro Novo',
            subtitle: '+12 Reputação, +8 Moral e +5 Colegas (-€1100)',
            buttonText: state.bensPessoais.contains('carro') ? 'COMPRADO' : '€1100',
            disabled: state.bensPessoais.contains('carro'),
            onTap: () => onBuyItem('carro'),
          ),
          _ClubActionCard(
            icon: Icons.watch_outlined,
            title: 'Relógio Desportivo',
            subtitle: '+6 Reputação e +5 Moral (-€350)',
            buttonText: state.bensPessoais.contains('relogio') ? 'COMPRADO' : '€350',
            disabled: state.bensPessoais.contains('relogio'),
            onTap: () => onBuyItem('relogio'),
          ),
          _ClubActionCard(
            icon: Icons.bolt,
            title: 'Bebida Energética Pré-Jogo',
            subtitle: 'Recuperação imediata de +35 Energia (-€60)',
            buttonText: '€60',
            onTap: () => onBuyItem('energetico'),
          ),
          _ClubActionCard(
            icon: Icons.restaurant,
            title: 'Jantar com o Plantel',
            subtitle: 'Reforça laços: +12 Colegas e +8 Moral (-€140)',
            buttonText: '€140',
            onTap: () => onBuyItem('jantar_colegas'),
          ),
          _ClubActionCard(
            icon: Icons.campaign,
            title: 'Oferecer Camisolas aos Adeptos',
            subtitle: 'Conquista a bancada: +14 Adeptos e +6 Moral (-€200)',
            buttonText: '€200',
            onTap: () => onBuyItem('oferta_adeptos'),
          ),
        ],
        const SizedBox(height: 16),

        // Patrocinadores Locais
        const Text(
          'Patrocinadores Distritais',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        ...DistritalData.patrocinadores.map((sp) {
          final active = state.patrocinador?.id == sp.id;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: active ? AppColors.greenTint : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? AppColors.green : AppColors.border,
              ),
            ),
            child: ListTile(
              title: Text(
                sp.nome,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
              subtitle: Text(
                '€${sp.valorPorJogo}/jogo • Bónus €${sp.bonusObjetivo} (${sp.descricaoObjetivo})',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.inkSecondary,
                ),
              ),
              trailing: active
                  ? const Chip(
                      label: Text('Ativo', style: TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    )
                  : OutlinedButton(
                      onPressed: () => onSelectSponsor(sp),
                      child: const Text('Assinar'),
                    ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Sala de Troféus
        const Text(
          'Sala de Troféus & Prémios',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        if (state.trofeus.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Ainda sem troféus conquistados. Luta pela subida, título ou Taça Distrital!',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 12.5),
            ),
          )
        else
          ...state.trofeus.map((t) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.amberSoft.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: AppColors.amber,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Época ${t.epoca} • ${t.titulo}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.amber,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          t.detalhe,
                          style: const TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),

        // Histórico de Decisões
        const Text(
          'Diário da Época',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        ...state.historico.take(10).map((entry) {
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'J${entry.jornada} • ${entry.titulo}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.detalhe,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: onExitToTitle,
          icon: const Icon(Icons.home_outlined),
          label: const Text('Voltar ao Menu Inicial'),
        ),
      ],
    );
  }
}

class _ClubActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonText;
  final bool disabled;
  final VoidCallback onTap;

  const _ClubActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    this.disabled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.green),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: AppColors.ink,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
        ),
        trailing: FilledButton(
          onPressed: disabled ? null : onTap,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: Colors.white,
          ),
          child: Text(
            buttonText,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
