import 'package:flutter/services.dart';

/// Serviço central de feedback tátil (vibração) e som leve do sistema.
class FeedbackService {
  static bool enabled = true;

  static void tap() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void kick() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
    SystemSound.play(SystemSoundType.click);
  }

  static void goal() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);
  }

  static void miss() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }

  /// Impacto seco na barra/poste sincronizado com screen shake
  static void postHit() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 55), () {
      if (enabled) HapticFeedback.mediumImpact();
    });
  }

  static void whistle() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
  }
}
