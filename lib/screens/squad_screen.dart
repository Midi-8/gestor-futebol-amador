import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/player.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/tactical_pitch_widget.dart';

class SquadScreen extends StatefulWidget {
  final CareerState state;
  final ValueChanged<Formation> onChangeFormation;
  final ValueChanged<TacticStyle> onChangeTactic;
  final ValueChanged<String> onToggleStarter;
  final void Function(String playerId, double x, double y) onMovePlayer;
  final void Function(String playerAId, String playerBId) onSwapPlayers;
  final VoidCallback onResetPositions;
  final VoidCallback onAutoPickBestEleven;
  final ValueChanged<String> onSellPlayer;
  final ValueChanged<String> onSetCaptain;
  final ValueChanged<String> onUnlockSkill;
  final ValueChanged<String> onBuyItem;
  final ValueChanged<String> onRenewContract;
  final ValueChanged<String> onSetAttackPartner;

  const SquadScreen({
    super.key,
    required this.state,
    required this.onChangeFormation,
    required this.onChangeTactic,
    required this.onToggleStarter,
    required this.onMovePlayer,
    required this.onSwapPlayers,
    required this.onResetPositions,
    required this.onAutoPickBestEleven,
    required this.onSellPlayer,
    required this.onSetCaptain,
    required this.onUnlockSkill,
    required this.onBuyItem,
    required this.onRenewContract,
    required this.onSetAttackPartner,
  });

  @override
  State<SquadScreen> createState() => _SquadScreenState();
}

class _SquadScreenState extends State<SquadScreen> {
  static final GameEngine _engine = GameEngine();
  String? _selectedForSwapId;
  bool _isDraggingPitch = false;

  void _handlePlayerSelectOrSwap(Player p) {
    if (widget.state.mode != GameMode.treinador) return;
    if (_selectedForSwapId == null) {
      setState(() => _selectedForSwapId = p.id);
    } else if (_selectedForSwapId == p.id) {
      setState(() => _selectedForSwapId = null);
    } else {
      final firstId = _selectedForSwapId!;
      setState(() => _selectedForSwapId = null);
      widget.onSwapPlayers(firstId, p.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final team = state.userTeam;
    final userPlayer = state.userPlayer;
    final startersCount =
        team.plantel.where((p) => p.titular && !p.estaIndisponivel).length;

    Player? selectedPlayer;
    if (_selectedForSwapId != null) {
      for (final p in team.plantel) {
        if (p.id == _selectedForSwapId) {
          selectedPlayer = p;
          break;
        }
      }
    }

    return ListView(
      physics: _isDraggingPitch ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      children: [
        // Barra de Química / Entrosamento do Onze
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.hub_outlined, size: 18, color: AppColors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'QUÍMICA DO ONZE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${state.quimicaOnze}/100',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: state.quimicaOnze / 100,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceMuted,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.green),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (state.mode == GameMode.jogador && userPlayer != null) ...[
          _UserPlayerCard(player: userPlayer, dinheiro: state.dinheiro),
          const SizedBox(height: 10),
          // Parceiro de Ataque / Química no Balneário
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PARCEIRO DE ATAQUE / TABELAS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: team.plantel
                      .where((p) =>
                          p.id != userPlayer.id &&
                          p.posicao != PlayerPosition.gr)
                      .take(4)
                      .map((mate) {
                    final sel = state.parceiroAtaqueId == mate.id;
                    return ChoiceChip(
                      label: Text(
                        '${mate.nome} (${mate.posicao.shortLabel})',
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: sel,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => widget.onSetAttackPartner(mate.id),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Evolução & Equipamento',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _UpgradeTile(
            icon: Icons.medical_services,
            title: 'Fisioterapia / Recuperação',
            subtitle: '+25 Energia e acelera recuperação de lesão',
            price: 180,
            onTap: () => widget.onBuyItem('fisio'),
          ),
          _UpgradeTile(
            icon: Icons.sports,
            title: 'Treino Privado Individual',
            subtitle: '+2 em Remate, Passe, Velocidade e Defesa',
            price: 300,
            onTap: () => widget.onBuyItem('treino_privado'),
          ),
          _UpgradeTile(
            icon: Icons.hiking,
            title: 'Chuteiras Pro (Nível ${state.nivelChuteiras}/3)',
            subtitle: '+4 Remate e +3 Velocidade',
            price: 450,
            disabled: state.nivelChuteiras >= 3,
            onTap: () => widget.onBuyItem('chuteiras'),
          ),
          const SizedBox(height: 14),
          const Text(
            'Habilidades Especiais (Por Mérito em Campo)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Conquistadas automaticamente através do teu rendimento, jogos, golos e assistências.',
            style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: 8),
          ...[
            (
              'pe_canhao',
              'Pé Canhão',
              'Remates mais rápidos e imunes ao vento (+4 Remate)',
              Icons.flash_on,
              'Meta: 8 golos na carreira (${state.carreiraGolosJogador}/8)',
              (state.carreiraGolosJogador / 8).clamp(0.0, 1.0),
            ),
            (
              'mestre_curva',
              'Mestre da Trivela',
              'Curva extra nos livres e cantos (+4 Passe)',
              Icons.turn_right,
              'Meta: 6 assistências (${state.carreiraAssistenciasJogador}/6)',
              (state.carreiraAssistenciasJogador / 6).clamp(0.0, 1.0),
            ),
            (
              'sangue_frio',
              'Sangue Frio',
              'GR 25% mais lento em penáltis e 1 contra 1',
              Icons.ac_unit,
              'Meta: Nota 8.5 num jogo ou Rep 55 (${state.reputacao}/55)',
              (state.reputacao / 55).clamp(0.0, 1.0),
            ),
            (
              'pulmao_aco',
              'Pulmão de Aço',
              '-40% desgaste físico em todos os jogos (+3 Vel.)',
              Icons.directions_run,
              'Meta: 15 jogos oficiais (${state.carreiraJogos}/15)',
              (state.carreiraJogos / 15).clamp(0.0, 1.0),
            ),
            (
              'cabeca_ouro',
              'Cabeça de Ouro',
              'Zona verde maior nos cabeceamentos (+3 Remate)',
              Icons.sports_soccer,
              'Meta: 5 golos e 10 jogos (${state.carreiraGolosJogador}/5G • ${state.carreiraJogos}/10J)',
              (((state.carreiraGolosJogador / 5).clamp(0.0, 1.0) +
                      (state.carreiraJogos / 10).clamp(0.0, 1.0)) /
                  2),
            ),
            (
              'muralha',
              'Muralha',
              'Reflexos extra nas defesas decisivas (+4 Defesa)',
              Icons.shield,
              'Meta: 5 jogos invicto (${state.recordeSerieInvicta}/5) ou 25 cortes (${state.carreiraCortesJogador}/25)',
              ((state.recordeSerieInvicta / 5) > (state.carreiraCortesJogador / 25)
                      ? (state.recordeSerieInvicta / 5)
                      : (state.carreiraCortesJogador / 25))
                  .clamp(0.0, 1.0),
            ),
          ].map((sk) {
            final owned = state.habilidadesJogador.contains(sk.$1);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: owned ? AppColors.greenTint : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: owned ? AppColors.green : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        owned ? AppColors.greenSoft : AppColors.background,
                    child: Icon(
                      sk.$4,
                      size: 18,
                      color: owned ? AppColors.green : AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              sk.$2,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: AppColors.ink,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: owned
                                    ? AppColors.green
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: owned
                                      ? AppColors.green
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                owned ? 'DESBLOQUEADA' : 'POR MÉRITO',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: owned
                                      ? Colors.white
                                      : AppColors.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sk.$3,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        if (!owned) ...[
                          const SizedBox(height: 6),
                          Text(
                            sk.$5,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: sk.$6,
                              minHeight: 5,
                              backgroundColor: AppColors.surfaceMuted,
                              valueColor: const AlwaysStoppedAnimation(
                                  AppColors.green),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Quadro Tático & Formação',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    if (state.posicoesTaticas.isNotEmpty)
                      TextButton(
                        onPressed: widget.onResetPositions,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text(
                          'Alinhar',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: Formation.values.map((f) {
                      final active = state.formacao == f;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            f.label,
                            style: TextStyle(
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                          selected: active,
                          onSelected: (_) => widget.onChangeFormation(f),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<TacticStyle>(
                  segments: TacticStyle.values
                      .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                      .toList(),
                  selected: {state.tatica},
                  onSelectionChanged: (v) => widget.onChangeTactic(v.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TacticalPitchWidget(
            formation: state.formacao,
            starters: team.plantel.where((p) => p.titular).toList(),
            customPositions: state.posicoesTaticas,
            selectedPlayerId: _selectedForSwapId,
            onPlayerTap: _handlePlayerSelectOrSwap,
            onPlayerMoved: widget.onMovePlayer,
            onDraggingChanged: (dragging) {
              if (_isDraggingPitch != dragging) {
                setState(() => _isDraggingPitch = dragging);
              }
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selectedPlayer != null
                  ? AppColors.amberSoft.withValues(alpha: 0.55)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selectedPlayer != null
                    ? AppColors.amber
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selectedPlayer != null
                      ? Icons.swap_horiz
                      : Icons.touch_app_outlined,
                  size: 16,
                  color: selectedPlayer != null
                      ? AppColors.amber
                      : AppColors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedPlayer != null
                        ? 'Selecionado: ${selectedPlayer.nome}. Toca noutro jogador no campo ou no banco para trocar!'
                        : 'Arrasta qualquer jogador no campo para o posicionar livremente, ou toca em 2 jogadores para trocar.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (selectedPlayer != null)
                  TextButton(
                    onPressed: () => setState(() => _selectedForSwapId = null),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Cancelar', style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        Row(
          children: [
            Text(
              'Plantel (${team.plantel.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (state.mode == GameMode.treinador) ...[
              OutlinedButton.icon(
                onPressed: () {
                  setState(() => _selectedForSwapId = null);
                  widget.onAutoPickBestEleven();
                },
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.auto_fix_high, size: 15),
                label: const Text('Auto-11', style: TextStyle(fontSize: 11.5)),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              'Titulares: $startersCount/11',
              style: TextStyle(
                color: startersCount == 11 ? AppColors.green : AppColors.amber,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ...team.plantel.map((p) {
          final saleValue = _engine.estimatePlayerSaleValue(p);
          final isSelected = _selectedForSwapId == p.id;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.amberSoft.withValues(alpha: 0.45)
                  : (p.isUser ? AppColors.greenTint : AppColors.surface),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppColors.amber
                    : (p.isUser ? AppColors.green : AppColors.border),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              onTap: state.mode == GameMode.treinador
                  ? () {
                      if (_selectedForSwapId != null) {
                        _handlePlayerSelectOrSwap(p);
                      } else {
                        widget.onToggleStarter(p.id);
                      }
                    }
                  : null,
              leading: CircleAvatar(
                backgroundColor: p.estaLesionado
                    ? AppColors.red
                    : (p.estaSuspenso
                        ? AppColors.amber
                        : (p.titular
                            ? AppColors.green
                            : AppColors.surfaceMuted)),
                child: Text(
                  p.posicao.shortLabel,
                  style: TextStyle(
                    color: (p.titular || p.estaIndisponivel)
                        ? Colors.white
                        : AppColors.inkSecondary,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${p.numero != null ? "#${p.numero} " : ""}${p.isUser ? "${p.nome} (Tu)" : p.nome}${state.capitaoId == p.id ? " (C)" : ""}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Text(
                    'OVR ${p.overall}',
                    style: const TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                p.estaLesionado
                    ? 'Lesionado (${p.lesaoJornadas} jorn.) • Energia ${p.energia}%'
                    : (p.estaSuspenso
                        ? 'Suspenso (${p.suspensoJornadas} jorn.) • Energia ${p.energia}%'
                        : '${p.titular ? "Titular" : "Suplente"} • Energia ${p.energia}% • ${p.golos}G • ${p.contratoEpocas} ép.${p.amarelos > 0 ? " • ${p.amarelos}A" : ""}${p.vermelhos > 0 ? " • ${p.vermelhos}V" : ""}'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.estaLesionado
                      ? AppColors.red
                      : (p.estaSuspenso
                          ? AppColors.amber
                          : AppColors.inkSecondary),
                ),
              ),
              trailing: state.mode == GameMode.treinador
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (p.titular && state.capitaoId != p.id)
                          IconButton(
                            tooltip: 'Nomear Capitão',
                            icon: const Icon(Icons.star_outline,
                                size: 18, color: AppColors.amber),
                            onPressed: () => widget.onSetCaptain(p.id),
                          ),
                        if (p.contratoEpocas <= 1)
                          TextButton(
                            onPressed: () => widget.onRenewContract(p.id),
                            child: const Text('Renovar',
                                style: TextStyle(fontSize: 11)),
                          )
                        else if (!p.titular && team.plantel.length > 13)
                          TextButton(
                            onPressed: () => widget.onSellPlayer(p.id),
                            child: Text(
                              'Vender €$saleValue',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                      ],
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }
}

class _UserPlayerCard extends StatelessWidget {
  final Player player;
  final int dinheiro;
  const _UserPlayerCard({required this.player, required this.dinheiro});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.green, width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.green,
                child: Text(
                  '${player.overall}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.nome,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '${player.posicao.label} • ${player.idade} anos • ${player.golos}G ${player.assistencias}A ${player.cortes}C (${player.jogos}J)',
                      style: const TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _AttrBadge(label: 'REM', val: player.remate),
              _AttrBadge(label: 'PAS', val: player.passe),
              _AttrBadge(label: 'VEL', val: player.velocidade),
              _AttrBadge(label: 'DEF', val: player.defesa),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttrBadge extends StatelessWidget {
  final String label;
  final int val;
  const _AttrBadge({required this.label, required this.val});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.greenSoft),
      ),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppColors.inkMuted)),
          Text(
            '$val',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int price;
  final bool disabled;
  final VoidCallback onTap;

  const _UpgradeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.price,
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
        title: Text(title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
              color: AppColors.ink,
            )),
        subtitle: Text(subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkSecondary,
            )),
        trailing: FilledButton(
          onPressed: disabled ? null : onTap,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Text(disabled ? 'MAX' : '€$price',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
