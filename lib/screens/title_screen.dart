import 'package:flutter/material.dart';
import '../data/challenges_data.dart';
import '../models/career_state.dart';
import '../services/game_engine.dart';
import '../services/save_service.dart';
import '../theme/app_theme.dart';
import 'challenges_screen.dart';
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
  List<CareerState?> _slots =
      List<CareerState?>.filled(SaveService.maxSlots, null);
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

  Future<void> _startNewCareer({
    int? targetSlot,
    bool forcePrologue = false,
  }) async {
    final slot = targetSlot ?? _firstEmptySlot;
    if (_slots[slot] != null &&
        targetSlot == null &&
        _slots.every((s) => s != null)) {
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
        title: const Text('Todos os slots ocupados'),
        content: const Text('Escolhe qual carreira queres substituir:'),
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

  Future<void> _openChallengesScreen() async {
    final slot = _firstEmptySlot;
    final chosen = await Navigator.of(context).push<ChallengeScenario>(
      MaterialPageRoute(
        builder: (_) => const ChallengesScreen(),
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
        title: const Row(
          children: [
            Icon(Icons.cloud_download_outlined, color: AppColors.green),
            SizedBox(width: 8),
            Expanded(child: Text('Importar Backup')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'O que é isto?',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Serve para recuperares ou transferires uma carreira de outro telemóvel ou navegador sem perderes o progresso.\n\n'
              '1. Na outra carreira, vai ao separador Clube e copia o código de backup (começa por DFC2:).\n'
              '2. Cola esse código em baixo — a carreira será restaurada no Slot ${targetSlot + 1}.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.inkSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Cola aqui o código DFC2:...',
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
                      'Código inválido ou incompleto! Verifica se copiaste o código DFC2: do princípio ao fim.',
                    ),
                  ),
                );
                return;
              }
              Navigator.of(ctx).pop(state);
            },
            child: const Text('Restaurar Carreira'),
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
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fundo: campo do banner
          Image.asset(
            'assets/icon/logo_banner.webp',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          // Gradiente escuro suave para garantir leitura limpa
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.58),
                  Colors.black.withValues(alpha: 0.70),
                  Colors.black.withValues(alpha: 0.88),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                // Ícone de Importar Backup no canto superior direito
                Positioned(
                  top: 8,
                  right: 12,
                  child: Tooltip(
                    message: 'Importar Backup',
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: _openImportDialog,
                        icon: const Icon(
                          Icons.cloud_download_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
                // Conteúdo principal
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 48, 24, 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Logo em destaque
                          Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/icon/logo_light.webp',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'RAÇA DISTRITAL',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.8,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Cada decisão fora e dentro de campo conta.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.white.withValues(alpha: 0.88),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (_loading)
                            const CircularProgressIndicator(color: Colors.white)
                          else ...[
                            if (hasAnySave) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'AS TUAS CARREIRAS',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white.withValues(alpha: 0.78),
                                    letterSpacing: 0.8,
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
                              const SizedBox(height: 14),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _startNewCareer(),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.green,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.sports_soccer),
                                label: const Text(
                                  'MODO CARREIRA',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openChallengesScreen,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.12),
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.55),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon:
                                    const Icon(Icons.flag_outlined, size: 19),
                                label: const Text(
                                  'MODO DESAFIOS',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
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
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.5)),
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
