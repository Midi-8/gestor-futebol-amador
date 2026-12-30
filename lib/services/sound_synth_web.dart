import 'dart:js_interop';

@JS('window.AudioContext')
external JSFunction? get _audioCtxCtor;

@JS('eval')
external void _evalJs(String code);

/// Síntese leve de áudio de estádio 100% offline via Web Audio API (0 KB de MP3).
class SoundSynth {
  static bool _ready = false;

  static void _ensureHelper() {
    if (_ready) return;
    try {
      if (_audioCtxCtor == null) return;
      _evalJs('''
        window.__rdAudio = window.__rdAudio || {
          ctx: null,
          getCtx() {
            if (!this.ctx) {
              const C = window.AudioContext || window.webkitAudioContext;
              if (C) this.ctx = new C();
            }
            if (this.ctx && this.ctx.state === 'suspended') this.ctx.resume();
            return this.ctx;
          },
          tone(freq, endFreq, dur, type, vol) {
            const c = this.getCtx();
            if (!c) return;
            const o = c.createOscillator();
            const g = c.createGain();
            o.type = type || 'sine';
            o.frequency.setValueAtTime(freq, c.currentTime);
            if (endFreq) o.frequency.exponentialRampToValueAtTime(endFreq, c.currentTime + dur);
            g.gain.setValueAtTime(vol || 0.14, c.currentTime);
            g.gain.exponentialRampToValueAtTime(0.001, c.currentTime + dur);
            o.connect(g); g.connect(c.destination);
            o.start(); o.stop(c.currentTime + dur);
          },
          kick() { this.tone(150, 48, 0.09, 'triangle', 0.22); },
          post() { this.tone(520, 210, 0.22, 'square', 0.14); },
          whistle() {
            this.tone(2650, 2820, 0.14, 'sine', 0.10);
            setTimeout(() => this.tone(2750, 2550, 0.18, 'sine', 0.10), 150);
          },
          goal() {
            this.tone(330, 440, 0.12, 'triangle', 0.14);
            setTimeout(() => this.tone(440, 660, 0.22, 'triangle', 0.16), 110);
          }
        };
      ''');
      _ready = true;
    } catch (_) {
      // Fallback silencioso se o browser bloquear AudioContext
    }
  }

  static void playKick() {
    _ensureHelper();
    try {
      _evalJs('window.__rdAudio && window.__rdAudio.kick();');
    } catch (_) {}
  }

  static void playGoal() {
    _ensureHelper();
    try {
      _evalJs('window.__rdAudio && window.__rdAudio.goal();');
    } catch (_) {}
  }

  static void playPostHit() {
    _ensureHelper();
    try {
      _evalJs('window.__rdAudio && window.__rdAudio.post();');
    } catch (_) {}
  }

  static void playWhistle() {
    _ensureHelper();
    try {
      _evalJs('window.__rdAudio && window.__rdAudio.whistle();');
    } catch (_) {}
  }
}
