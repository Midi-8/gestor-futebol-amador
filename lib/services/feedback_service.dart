import 'package:flutter/services.dart';
import 'sound_synth_stub.dart'
    if (dart.library.js_interop) 'sound_synth_web.dart';

/// Serviço central de feedback tátil (vibração) e som leve sintetizado (Web Audio / Sistema).
class FeedbackService {
  static bool enabled = true;

  static void tap() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void kick() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
    SoundSynth.playKick();
  }

  static void goal() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    SoundSynth.playGoal();
  }

  static void miss() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }

  /// Impacto seco na barra/poste sincronizado com screen shake
  static void postHit() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    SoundSynth.playPostHit();
    Future.delayed(const Duration(milliseconds: 55), () {
      if (enabled) HapticFeedback.mediumImpact();
    });
  }

  static void whistle() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    SoundSynth.playWhistle();
  }
}
