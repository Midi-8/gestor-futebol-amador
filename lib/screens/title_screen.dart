import 'package:flutter/material.dart';
import '../models/career_state.dart';
import '../services/save_service.dart';
import '../theme/app_theme.dart';
import 'game_shell_screen.dart';
import 'new_career_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  final SaveService _saveService = SaveService();
  CareerState? _savedCareer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkSave();
  }

  Future<void> _checkSave() async {
    final saved = await _saveService.loadCareer();
    if (!mounted) return;
    setState(() {
      _savedCareer = saved;
      _loading = false;
    });
  }

  Future<void> _continueCareer() async {
    if (_savedCareer == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameShellScreen(initialState: _savedCareer!),
      ),
    );
    _checkSave();
  }

  Future<void> _startNewCareer() async {
    final created = await Navigator.of(context).push<CareerState>(
      MaterialPageRoute(builder: (_) => const NewCareerScreen()),
    );
    if (created != null && mounted) {
      await _saveService.saveCareer(created);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GameShellScreen(initialState: created),
        ),
      );
      _checkSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.greenSoft,
                      border: Border.all(
                        color: AppColors.green,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.sports_soccer,
                      size: 58,
                      color: AppColors.green,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'DISTRITAL FC',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Mini FM & Estilo NSS no Futebol Distrital.\nCada decisão fora e dentro de campo conta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 36),
                  if (_loading)
                    const CircularProgressIndicator(color: AppColors.green)
                  else ...[
                    if (_savedCareer != null) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _continueCareer,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            'CONTINUAR (${_savedCareer!.userTeam.sigla} • J${_savedCareer!.jornadaAtual})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _startNewCareer,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(
                            color: AppColors.ink,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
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
                  ],
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: const [
                      _FeaturePill(label: 'Treinador ou Jogador'),
                      _FeaturePill(label: 'Mini-Jogo 2D'),
                      _FeaturePill(label: 'Dilemas Distritais'),
                      _FeaturePill(label: '100% Offline'),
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
