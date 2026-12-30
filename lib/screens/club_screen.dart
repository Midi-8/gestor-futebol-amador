import 'package:flutter/material.dart';
import '../data/achievements_data.dart';
import '../data/distrital_data.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/sponsor.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';

class ClubScreen extends StatefulWidget {
  final CareerState state;
  final ValueChanged<Sponsor> onSelectSponsor;
  final ValueChanged<String> onBuyItem;
  final VoidCallback onPromoteYouth;
  final ValueChanged<int> onSetTicketPrice;
  final VoidCallback onTakeLoan;
  final VoidCallback onRepayLoan;
  final VoidCallback onTriggerMatchBonus;
  final ValueChanged<String> onHireStaff;
  final ValueChanged<String> onRenameStadium;
  final VoidCallback onUpgradeStands;
  final VoidCallback onExportSave;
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
    required this.onHireStaff,
    required this.onRenameStadium,
    required this.onUpgradeStands,
    required this.onExportSave,
    required this.onExitToTitle,
  });

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  String _diaryFilter = 'tudo';
  bool _showAllHistory = false;

  bool _matchesFilter(String title, String detail) {
    if (_diaryFilter == 'tudo') return true;
    final text = '$title $detail'.toLowerCase();
    if (_diaryFilter == 'jogos') {
      return text.contains('vitória') ||
          text.contains('empate') ||
          text.contains('derrota') ||
          text.contains('taça') ||
          text.contains('folga');
    }
    if (_diaryFilter == 'financas') {
      return text.contains('€') ||
          text.contains('patrocinador') ||
          text.contains('empréstimo') ||
          text.contains('venda') ||
          text.contains('reforço');
    }
    return !text.contains('vitória') &&
        !text.contains('empate') &&
        !text.contains('derrota');
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final team = state.userTeam;
    final filteredHistory = state.historico
        .where((e) => _matchesFilter(e.titulo, e.detalhe))
        .toList();
    final visibleHistory = _showAllHistory
        ? filteredHistory
        : filteredHistory.take(10).toList();
    final winPct = state.carreiraJogos > 0
        ? ((state.carreiraVitorias / state.carreiraJogos) * 100).round()
        : 0;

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
                          : 'Saldo Futebol',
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
                    if (state.mode == GameMode.jogador) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Conta Trabalho / Vida: €${state.dinheiroTrabalho}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Salário Clube: €${state.userPlayer?.salarioJogo ?? 220}/mês • Próximo pagamento: J${((state.jornadaAtual - 1) ~/ 4 + 1) * 4}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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

        // Resumo de Custos Fixos (Transparência Económica — Fase 3)
        Builder(builder: (context) {
          if (state.mode == GameMode.treinador) {
            final c = GameEngine.clubFixedCostsPerRound(state);
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long,
                          size: 16, color: AppColors.ink),
                      const SizedBox(width: 6),
                      const Text(
                        'CUSTOS FIXOS POR JORNADA',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '-€${c.total}/jorn.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Relvado/Campo: €${c.relvado} • Bar/Academia: €${c.estruturas} • Deslocações/Arbitragem: €${c.operacao}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            );
          } else {
            final e = GameEngine.playerMonthlyExpenses(state);
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long,
                          size: 16, color: AppColors.ink),
                      const SizedBox(width: 6),
                      const Text(
                        'DESPESAS MENSAIS (A CADA 4 JORNADAS)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '-€${e.total}/mês',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Habitação: €${e.renda} • Transporte: €${e.transporte} • Impostos/Estilo: €${e.impostos}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            );
          }
        }),

        // Parque de Jogos, Bancadas & Equipa Técnica (Modo Treinador)
        if (state.mode == GameMode.treinador) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stadium_outlined,
                        size: 18, color: AppColors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.nomeEstadioEfetivo,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final ctrl =
                            TextEditingController(text: state.nomeEstadioEfetivo);
                        final nextName = await showDialog<String>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Renomear Parque de Jogos'),
                            content: TextField(
                              controller: ctrl,
                              maxLength: 28,
                              decoration: const InputDecoration(
                                hintText: 'Ex: Campo Municipal da Vila',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Cancelar'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(ctx, ctrl.text),
                                child: const Text('Guardar'),
                              ),
                            ],
                          ),
                        );
                        ctrl.dispose();
                        if (nextName != null && nextName.trim().isNotEmpty) {
                          widget.onRenameStadium(nextName);
                        }
                      },
                      child: const Text('Editar'),
                    ),
                  ],
                ),
                Text(
                  'Bancadas: Nível ${state.nivelBancada}/3 (+€${(state.nivelBancada - 1) * 45}/jogo em casa)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed:
                        state.nivelBancada >= 3 ? null : widget.onUpgradeStands,
                    icon: const Icon(Icons.construction, size: 16),
                    label: Text(
                      state.nivelBancada >= 3
                          ? 'Bancada Coberta (Máximo)'
                          : 'Expandir Bancadas (€${state.nivelBancada == 1 ? 600 : 1100})',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                const Text(
                  'EQUIPA TÉCNICA RECRUTÁVEL (+€30/jorn.)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [
                    ('adjunto', 'Adjunto (€450)'),
                    ('fisico', 'Prep. Físico (€400)'),
                    ('gr', 'Tr. GR (€380)'),
                  ].map((st) {
                    final active = state.staffContratado == st.$1;
                    return ChoiceChip(
                      label: Text(
                        active ? '${st.$2} (Ativo)' : st.$2,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: active,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => widget.onHireStaff(st.$1),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],

        // Hall of Fame & Recordes da Carreira
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.workspace_premium,
                      size: 17, color: AppColors.green),
                  SizedBox(width: 6),
                  Text(
                    'HALL OF FAME & RECORDES',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Maior Goleada: ${state.recordeMaiorGoleadaTexto ?? "Ainda sem vitórias"}',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 3),
              Text(
                'Série Invicta Recorde: ${state.recordeSerieInvicta} jogo(s) (atual: ${state.serieInvictaAtual}) • Melhor Nota: ${state.recordeMelhorNota.toStringAsFixed(1)}',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
              ),
            ],
          ),
        ),

        // Identidade & Personalidade Distrital
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.badge_outlined,
                      color: AppColors.green, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'IDENTIDADE • ${state.alcunhaDistrital.toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Disciplina: ${state.nivelDisciplina}/100',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Lealdade: ${state.nivelLealdade}/100',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (state.rivalId != null &&
                  state.equipas.any((t) => t.id == state.rivalId)) ...[
                const SizedBox(height: 4),
                Text(
                  'Rival Direto: ${state.teamById(state.rivalId!).nome} (Clássico 2x bilheteira)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.amber,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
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
                  onSelectionChanged: (v) => widget.onSetTicketPrice(v.first),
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
            onTap: widget.onTriggerMatchBonus,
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
                  onPressed: widget.onRepayLoan,
                  child: const Text('Liquidar'),
                )
              else
                FilledButton(
                  onPressed: widget.onTakeLoan,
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
          onTap: () => widget.onBuyItem('fisio'),
        ),
        if (state.mode == GameMode.treinador) ...[
          _ClubActionCard(
            icon: Icons.grass,
            title: 'Melhorar Relvado (Nível ${state.nivelRelvado}/3)',
            subtitle: 'Evolui de Pelado -> Sintético -> Relva Natural (-€1200)',
            buttonText: state.nivelRelvado >= 3 ? 'MAX' : '€1200',
            disabled: state.nivelRelvado >= 3,
            onTap: () => widget.onBuyItem('relvado'),
          ),
          _ClubActionCard(
            icon: Icons.local_cafe_outlined,
            title: 'Bar / Sede do Clube (Nível ${state.nivelBar}/3)',
            subtitle: 'Gera +€120 (N2) ou +€260 (N3) em cada jogo em casa (-€700)',
            buttonText: state.nivelBar >= 3 ? 'MAX' : '€700',
            disabled: state.nivelBar >= 3,
            onTap: () => widget.onBuyItem('bar_clube'),
          ),
          _ClubActionCard(
            icon: Icons.apartment_outlined,
            title: 'Centro de Formação (Nível ${state.nivelAcademia}/3)',
            subtitle: 'Aumenta a qualidade (OVR) dos jovens promovidos (-€850)',
            buttonText: state.nivelAcademia >= 3 ? 'MAX' : '€850',
            disabled: state.nivelAcademia >= 3,
            onTap: () => widget.onBuyItem('academia_infra'),
          ),
          _ClubActionCard(
            icon: Icons.school_outlined,
            title: 'Academia: Promover Jovem (17-18 anos)',
            subtitle: state.jovemPromovidoEstaEpoca
                ? 'Já promoveste um jovem esta época'
                : 'Sobe um talento da formação para os seniores (-€150)',
            buttonText: state.jovemPromovidoEstaEpoca ? 'FEITO' : '€150',
            disabled: state.jovemPromovidoEstaEpoca,
            onTap: widget.onPromoteYouth,
          ),
        ] else ...[
          _ClubActionCard(
            icon: Icons.work_outline,
            title: 'Agente Desportivo (Nível ${state.nivelAgente}/3)',
            subtitle: '+€40 extra por jogo por nível e +5 Reputação (-€550)',
            buttonText: state.nivelAgente >= 3 ? 'MAX' : '€550',
            disabled: state.nivelAgente >= 3,
            onTap: () => widget.onBuyItem('agente'),
          ),
          _ClubActionCard(
            icon: Icons.store_outlined,
            title: 'Investir no Café da Vila (Negócio)',
            subtitle: state.bensPessoais.contains('cafe_vila')
                ? 'Ativo! A render +€75 passivos por jornada'
                : 'Rendimento passivo de +€75 em todas as jornadas (-€1600)',
            buttonText: state.bensPessoais.contains('cafe_vila') ? 'ATIVO' : '€1600',
            disabled: state.bensPessoais.contains('cafe_vila'),
            onTap: () => widget.onBuyItem('cafe_vila'),
          ),
          _ClubActionCard(
            icon: Icons.directions_car_outlined,
            title: 'Comprar Carro Novo',
            subtitle: '+12 Reputação, +8 Moral e +5 Colegas (-€1100)',
            buttonText: state.bensPessoais.contains('carro') ? 'COMPRADO' : '€1100',
            disabled: state.bensPessoais.contains('carro'),
            onTap: () => widget.onBuyItem('carro'),
          ),
          _ClubActionCard(
            icon: Icons.watch_outlined,
            title: 'Relógio Desportivo',
            subtitle: '+6 Reputação e +5 Moral (-€350)',
            buttonText: state.bensPessoais.contains('relogio') ? 'COMPRADO' : '€350',
            disabled: state.bensPessoais.contains('relogio'),
            onTap: () => widget.onBuyItem('relogio'),
          ),
          _ClubActionCard(
            icon: Icons.bolt,
            title: 'Bebida Energética Pré-Jogo',
            subtitle: 'Recuperação imediata de +35 Energia (-€60)',
            buttonText: '€60',
            onTap: () => widget.onBuyItem('energetico'),
          ),
          _ClubActionCard(
            icon: Icons.restaurant,
            title: 'Jantar com o Plantel',
            subtitle: 'Reforça laços: +12 Colegas e +8 Moral (-€140)',
            buttonText: '€140',
            onTap: () => widget.onBuyItem('jantar_colegas'),
          ),
          _ClubActionCard(
            icon: Icons.campaign,
            title: 'Oferecer Camisolas aos Adeptos',
            subtitle: 'Conquista a bancada: +14 Adeptos e +6 Moral (-€200)',
            buttonText: '€200',
            onTap: () => widget.onBuyItem('oferta_adeptos'),
          ),
          _ClubActionCard(
            icon: Icons.favorite_outline,
            title: 'Jantar em Família / Namorada',
            subtitle: '+16 Vida Pessoal e +8 Moral (-€80)',
            buttonText: '€80',
            onTap: () => widget.onBuyItem('jantar_familia'),
          ),
          _ClubActionCard(
            icon: Icons.beach_access_outlined,
            title: 'Escapadinha de Fim de Semana',
            subtitle: '+28 Vida Pessoal, +15 Energia e +12 Moral (-€240)',
            buttonText: '€240',
            onTap: () => widget.onBuyItem('escapadinha'),
          ),
        ],
        const SizedBox(height: 16),

        // Patrocinadores Locais do Clube (exclusivo Modo Treinador)
        if (state.mode == GameMode.treinador) ...[
          const Text(
            'Patrocinadores Distritais do Clube',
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
                        onPressed: () => widget.onSelectSponsor(sp),
                        child: const Text('Assinar'),
                      ),
              ),
            );
          }),
          const SizedBox(height: 16),
        ],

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

        // Totais de Carreira & Arquivo de Épocas
        const Text(
          'Totais de Carreira & Arquivo de Épocas',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _CareerStatCol(label: 'Jogos', value: '${state.carreiraJogos}'),
              _CareerStatCol(
                label: 'V-E-D',
                value:
                    '${state.carreiraVitorias}-${state.carreiraEmpates}-${state.carreiraDerrotas}',
              ),
              _CareerStatCol(label: '% Vitórias', value: '$winPct%'),
              if (state.mode == GameMode.jogador)
                _CareerStatCol(
                  label: 'G / A Total',
                  value:
                      '${state.carreiraGolosJogador}G ${state.carreiraAssistenciasJogador}A',
                )
              else
                _CareerStatCol(
                  label: 'Épocas',
                  value: '${state.epoca}',
                ),
            ],
          ),
        ),
        if (state.historicoEpocas.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...state.historicoEpocas.map((s) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Época ${s.epoca} • ${s.clubeNome}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.greenSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${s.posicaoFinal}.º • ${s.desfecho}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.associacaoNome} (${s.divisao}) • ${s.pontos} pts • ${s.vitorias}V ${s.empates}E ${s.derrotas}D • ${s.golosMarcados}:${s.golosSofridos}${state.mode == GameMode.jogador ? " • ${s.golosJogador}G ${s.assistenciasJogador}A" : ""}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 16),

        // Conquistas / Medalhas (16)
        Row(
          children: [
            const Text(
              'Medalhas & Conquistas',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            Text(
              '${state.conquistasDesbloqueadas.length}/${AchievementsData.all.length}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AppColors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: AchievementsData.all.map((a) {
            final unlocked = state.conquistasDesbloqueadas.contains(a.id);
            return Tooltip(
              message: a.descricao,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: unlocked ? AppColors.greenTint : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: unlocked ? AppColors.green : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      unlocked ? Icons.military_tech : Icons.lock_outline,
                      size: 14,
                      color: unlocked ? AppColors.green : AppColors.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      a.titulo,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight:
                            unlocked ? FontWeight.w800 : FontWeight.w500,
                        color: unlocked ? AppColors.ink : AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Histórico de Decisões Filtrável (até 120 registos)
        Row(
          children: [
            Text(
              'Diário (${filteredHistory.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            if (filteredHistory.length > 10)
              TextButton(
                onPressed: () =>
                    setState(() => _showAllHistory = !_showAllHistory),
                child: Text(
                  _showAllHistory ? 'Ver menos' : 'Ver todos',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
        Wrap(
          spacing: 6,
          children: [
            ('tudo', 'Tudo'),
            ('jogos', 'Jogos'),
            ('financas', 'Finanças'),
            ('decisoes', 'Decisões'),
          ].map((f) {
            return ChoiceChip(
              label: Text(f.$2, style: const TextStyle(fontSize: 11.5)),
              selected: _diaryFilter == f.$1,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(() => _diaryFilter = f.$1),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        ...visibleHistory.map((entry) {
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
        FilledButton.icon(
          onPressed: widget.onExportSave,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.ink,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          icon: const Icon(Icons.copy_all_outlined, size: 18),
          label: const Text(
            'Copiar Código de Backup (DFC2)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: widget.onExitToTitle,
          icon: const Icon(Icons.home_outlined),
          label: const Text('Voltar ao Menu Inicial (Trocar Slot)'),
        ),
      ],
    );
  }
}

class _CareerStatCol extends StatelessWidget {
  final String label;
  final String value;
  const _CareerStatCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: AppColors.green,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w600,
          ),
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
