import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../models/game_mode.dart';
import '../models/player.dart';
import '../theme/app_theme.dart';
import '../widgets/tactical_pitch_widget.dart';

class SquadScreen extends StatelessWidget {
  final CareerState state;
  final ValueChanged<Formation> onChangeFormation;
  final ValueChanged<TacticStyle> onChangeTactic;
  final ValueChanged<String> onToggleStarter;
  final ValueChanged<String> onBuyItem;
  final ValueChanged<String> onRenewContract;

  const SquadScreen({
    super.key,
    required this.state,
    required this.onChangeFormation,
    required this.onChangeTactic,
    required this.onToggleStarter,
    required this.onBuyItem,
    required this.onRenewContract,
  });

  @override
  Widget build(BuildContext context) {
    final team = state.userTeam;
    final userPlayer = state.userPlayer;
    final startersCount = team.plantel.where((p) => p.titular).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (state.mode == GameMode.jogador && userPlayer != null) ...[
          _UserPlayerCard(player: userPlayer, dinheiro: state.dinheiro),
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
            onTap: () => onBuyItem('fisio'),
          ),
          _UpgradeTile(
            icon: Icons.sports,
            title: 'Treino Privado Individual',
            subtitle: '+2 em Remate, Passe, Velocidade e Defesa',
            price: 300,
            onTap: () => onBuyItem('treino_privado'),
          ),
          _UpgradeTile(
            icon: Icons.hiking,
            title: 'Chuteiras Pro (Nível ${state.nivelChuteiras}/3)',
            subtitle: '+4 Remate e +3 Velocidade',
            price: 450,
            disabled: state.nivelChuteiras >= 3,
            onTap: () => onBuyItem('chuteiras'),
          ),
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
                const Text(
                  'Sistema Tático',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<Formation>(
                  segments: Formation.values
                      .map((f) => ButtonSegment(value: f, label: Text(f.label)))
                      .toList(),
                  selected: {state.formacao},
                  onSelectionChanged: (v) => onChangeFormation(v.first),
                ),
                const SizedBox(height: 10),
                SegmentedButton<TacticStyle>(
                  segments: TacticStyle.values
                      .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                      .toList(),
                  selected: {state.tatica},
                  onSelectionChanged: (v) => onChangeTactic(v.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TacticalPitchWidget(
            formation: state.formacao,
            starters: team.plantel.where((p) => p.titular).toList(),
            onPlayerTap: (p) => onToggleStarter(p.id),
          ),
          const SizedBox(height: 16),
        ],

        Row(
          children: [
            Text(
              'Plantel (${team.plantel.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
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
        if (state.mode == GameMode.treinador)
          const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 10),
            child: Text(
              'Toca num jogador para alternar entre Titular e Suplente.',
              style: TextStyle(color: AppColors.inkMuted, fontSize: 12),
            ),
          )
        else
          const SizedBox(height: 10),

        ...team.plantel.map((p) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: p.isUser ? AppColors.greenTint : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: p.isUser ? AppColors.green : AppColors.border,
              ),
            ),
            child: ListTile(
              onTap: state.mode == GameMode.treinador
                  ? () => onToggleStarter(p.id)
                  : null,
              leading: CircleAvatar(
                backgroundColor: p.estaLesionado
                    ? AppColors.red
                    : (p.titular ? AppColors.green : AppColors.surfaceMuted),
                child: Text(
                  p.posicao.shortLabel,
                  style: TextStyle(
                    color: (p.titular || p.estaLesionado)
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
                      '${p.numero != null ? "#${p.numero} " : ""}${p.isUser ? "${p.nome} (Tu)" : p.nome}',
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
                    : '${p.titular ? "Titular" : "Suplente"} • Energia ${p.energia}% • ${p.golos}G • ${p.contratoEpocas} ép.${p.amarelos > 0 ? " • ${p.amarelos}A" : ""}${p.vermelhos > 0 ? " • ${p.vermelhos}V" : ""}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.estaLesionado
                      ? AppColors.red
                      : AppColors.inkSecondary,
                ),
              ),
              trailing: (state.mode == GameMode.treinador && p.contratoEpocas <= 1)
                  ? TextButton(
                      onPressed: () => onRenewContract(p.id),
                      child: const Text('Renovar', style: TextStyle(fontSize: 11.5)),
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
                      '${player.posicao.label} • ${player.idade} anos • ${player.golos}G ${player.assistencias}A (${player.jogos}J)',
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
