import 'package:flutter/material.dart';
import '../data/challenges_data.dart';
import '../models/career_state.dart';
import '../services/game_engine.dart';
import '../services/save_service.dart';
import '../theme/app_theme.dart';
import 'game_shell_screen.dart';
import 'new_career_screen.dart';
import 'quick_onboarding_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  final SaveService _saveService = SaveService();
  List<CareerState?> _slots = List<CareerState?>.filled(SaveService.maxSlots, null);
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    final loaded = await _saveService.loadAllSlots();
    if (!mounted) return;
    setState(() {
      _slots = loaded;
      _loading = false;
    });
  }

  int get _firstEmptySlot {
    for (int i = 0; i < _slots.length; i++) {
      if (_slots[i] == null) return i;
    }
    return 0;
  }

  Future<void> _openSlot(int slot) async {
    final career = _slots[slot];
    if (career == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameShellScreen(
          initialState: career,
          slotIndex: slot,
        ),
      ),
    );
    _loadSlots();
  }

  Future<void> _startNewCareer({int? targetSlot, bool forcePrologue = false}) async {
    final slot = targetSlot ?? _firstEmptySlot;
    if (_slots[slot] != null && targetSlot == null && _slots.every((s) => s != null)) {
      final chosen = await _pickSlotToOverwrite();
      if (chosen == null || !mounted) return;
      return _startNewCareer(targetSlot: chosen, forcePrologue: forcePrologue);
    }

    final isFirstTimePlayer = _slots.every((s) => s == null);
    final created = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(
        builder: (_) => (isFirstTimePlayer || forcePrologue)
            ? const QuickOnboardingScreen()
            : const NewCareerScreen(),
      ),
    );
    if (created != null && mounted) {
      await _saveService.saveCareer(created, slot: slot);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GameShellScreen(
            initialState: created,
            slotIndex: slot,
          ),
        ),
      );
      _loadSlots();
    }
  }

  Future<int?> _pickSlotToOverwrite() async {
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Todos os 3 slots ocupados'),
        content: const Text('Escolhe qual slot queres substituir:'),
        actions: [
          for (int i = 0; i < _slots.length; i++)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(i),
              child: Text(
                'Slot ${i + 1} (${_slots[i]?.userTeam.sigla ?? ""})',
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteSlot(int slot) async {
    final c = _slots[slot];
    if (c == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Apagar Slot ${slot + 1}?'),
        content: Text(
          'Vais apagar permanentemente a carreira de ${c.managerOrPlayerName} no ${c.userTeam.nome} (Época ${c.epoca}).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _saveService.deleteCareer(slot: slot);
      _loadSlots();
    }
  }

  Future<void> _openChallengesDialog() async {
    final slot = _firstEmptySlot;
    final chosen = await showDialog<ChallengeScenario>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modo Desafios (Missões Rápidas)'),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ChallengesData.scenarios.map((s) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.titulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.subtitulo,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.objetivo,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(s),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Jogar Desafio'),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    final engine = GameEngine();
    final created = engine.createChallengeCareer(chosen);
    await _saveService.saveCareer(created, slot: slot);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameShellScreen(
          initialState: created,
          slotIndex: slot,
        ),
      ),
    );
    _loadSlots();
  }

  Future<void> _openImportDialog() async {
    final controller = TextEditingController();
    final targetSlot = _firstEmptySlot;
    final imported = await showDialog<CareerState>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar Código de Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cola o código DFC2:... exportado do separador Clube. Será guardado no Slot ${targetSlot + 1}.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'DFC2:...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final state = _saveService.importCareerCode(controller.text);
              if (state == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Código inválido ou corrompido! Verifica se copiaste tudo.',
                    ),
                  ),
                );
                return;
              }
              Navigator.of(ctx).pop(state);
            },
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (imported != null && mounted) {
      await _saveService.saveCareer(imported, slot: targetSlot);
      await _loadSlots();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Carreira importada no Slot ${targetSlot + 1} (${imported.userTeam.nome})!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAnySave = _slots.any((s) => s != null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: Image.asset(
                        'assets/icon/logo_banner.webp',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'RAÇA DISTRITAL',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mini FM & Estilo NSS no Futebol Distrital.\nCada decisão fora e dentro de campo conta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (_loading)
                    const CircularProgressIndicator(color: AppColors.green)
                  else ...[
                    if (hasAnySave) ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'AS TUAS CARREIRAS (3 SLOTS)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkMuted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (int i = 0; i < _slots.length; i++)
                        _SlotCard(
                          slotIndex: i,
                          career: _slots[i],
                          onPlay: () => _openSlot(i),
                          onCreate: () => _startNewCareer(targetSlot: i),
                          onDelete: () => _confirmDeleteSlot(i),
                        ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _startNewCareer(),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text(
                          'NOVA CARREIRA',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openChallengesDialog,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.green,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.green),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        label: const Text(
                          'MODO DESAFIOS (MISSÕES)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openImportDialog,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text(
                          'IMPORTAR BACKUP (DFC2)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _FeaturePill(label: '3 Slots Offline'),
                      _FeaturePill(label: '22 Associações'),
                      _FeaturePill(label: '12 Mini-Jogos 2D'),
                      _FeaturePill(label: 'Modo Desafios'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final int slotIndex;
  final CareerState? career;
  final VoidCallback onPlay;
  final VoidCallback onCreate;
  final VoidCallback onDelete;

  const _SlotCard({
    required this.slotIndex,
    required this.career,
    required this.onPlay,
    required this.onCreate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (career == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: ListTile(
          dense: true,
          onTap: onCreate,
          leading: CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.surfaceMuted,
            child: Text(
              '${slotIndex + 1}',
              style: const TextStyle(
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          title: Text(
            'Slot ${slotIndex + 1} • Vazio',
            style: const TextStyle(
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          trailing: const Icon(Icons.add, color: AppColors.green, size: 20),
        ),
      );
    }

    final c = career!;
    final team = c.userTeam;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.45)),
      ),
      child: ListTile(
        onTap: onPlay,
        leading: CircleAvatar(
          backgroundColor: Color(team.corPrimaria),
          child: Text(
            team.sigla,
            style: TextStyle(
              color: Color(team.corSecundaria),
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
        title: Text(
          '${c.managerOrPlayerName} • ${team.nome}',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: AppColors.ink,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Slot ${slotIndex + 1} • ${c.mode.label} • Época ${c.epoca} • J${c.jornadaAtual} • ${c.posicaoAtual}.º',
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Apagar slot',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline,
                  size: 18, color: AppColors.inkMuted),
            ),
            const Icon(Icons.play_arrow_rounded, color: AppColors.green),
          ],
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final String label;
  const _FeaturePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.inkSecondary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
