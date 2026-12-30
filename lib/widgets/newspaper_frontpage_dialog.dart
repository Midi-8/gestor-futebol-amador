import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NewspaperFrontpageDialog extends StatelessWidget {
  final String editionTag;
  final String headline;
  final String subheadline;
  final String scoreLine;
  final List<String> sideNotes;

  const NewspaperFrontpageDialog({
    super.key,
    required this.editionTag,
    required this.headline,
    required this.subheadline,
    required this.scoreLine,
    this.sideNotes = const [],
  });

  static Future<void> show(
    BuildContext context, {
    required String editionTag,
    required String headline,
    required String subheadline,
    required String scoreLine,
    List<String> sideNotes = const [],
  }) {
    return showDialog(
      context: context,
      builder: (_) => NewspaperFrontpageDialog(
        editionTag: editionTag,
        headline: headline,
        subheadline: subheadline,
        scoreLine: scoreLine,
        sideNotes: sideNotes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.ink, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icon/logo_horizontal.webp',
                height: 36,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 8),
              // Cabeçalho estilo jornal desportivo minimalista
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'JORNAL DISTRITAL',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.2,
                      ),
                    ),
                    Text(
                      editionTag.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  scoreLine,
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                headline.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subheadline,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.inkSecondary,
                  height: 1.35,
                ),
              ),
              if (sideNotes.isNotEmpty) ...[
                const Divider(height: 22, color: AppColors.border),
                ...sideNotes.take(3).map(
                      (n) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '• $n',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'FECHAR EDIÇÃO',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
