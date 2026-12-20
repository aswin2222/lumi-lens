import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'visionguard_messages.dart';
import 'visionguard_models.dart';

/// Prioritized, duplicate-suppressed offline TTS guidance engine.
/// Critical warnings interrupt lower-priority announcements immediately.
class OfflineVoiceGuidanceService {
  final _tts = FlutterTts();
  bool _ready = false;
  bool _speaking = false;
  bool get isSpeaking => _speaking;

  /// Goes up with each sentence, so an interrupted one never marks the next one
  /// as finished.
  int _turn = 0;
  VgPriority? _currentPriority;

  final Map<String, int> _lastSpokenAtMs = {};
  final Map<String, String> _lastStateByKey = {};
  int _lastAnySpokenAtMs = 0;

  Future<void> _ensureReady(double rate, double volume) async {
    if (!_ready) {
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    }
    await _tts.setSpeechRate(rate);
    await _tts.setVolume(volume);
  }

  Future<bool> hasOfflineVoice(VgLang lang) async {
    try {
      return await _tts.isLanguageInstalled(lang.bcpCode) == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> announceKey(
    String messageKey, {
    required VgLang lang,
    required VgPriority priority,
    required double rate,
    required double volume,
    String? dedupeKey,
    int cooldownMs = 2600,
  }) =>
      announceText(
        VisionGuardMessages.get(messageKey, lang),
        lang: lang,
        priority: priority,
        rate: rate,
        volume: volume,
        dedupeKey: dedupeKey ?? messageKey,
        cooldownMs: cooldownMs,
      );

  Future<void> announceText(
    String text, {
    required VgLang lang,
    required VgPriority priority,
    required double rate,
    required double volume,
    required String dedupeKey,
    int cooldownMs = 2600,
    bool always = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastKeyMs = _lastSpokenAtMs[dedupeKey] ?? 0;
    final prevState = _lastStateByKey[dedupeKey];
    // Stationary unchanged objects use a longer reminder cooldown (8s) so we
    // never repeat the same warning continuously.
    final unchanged = prevState == text && priority != VgPriority.critical;
    final effectiveCooldown = priority == VgPriority.critical
        ? 1600
        : (unchanged ? 8000 : cooldownMs);
    if (!always && now - lastKeyMs < effectiveCooldown) return;

    // If speaking, only critical/system messages interrupt lower priority.
    if (_speaking) {
      final cur = _currentPriority ?? VgPriority.general;
      if (priority.index >= cur.index) return;
      await _tts.stop();
    } else if (!always &&
        priority != VgPriority.critical &&
        priority != VgPriority.system &&
        now - _lastAnySpokenAtMs < 1100) {
      return;
    }

    _lastSpokenAtMs[dedupeKey] = now;
    _lastStateByKey[dedupeKey] = text;
    _lastAnySpokenAtMs = now;
    _speaking = true;
    _currentPriority = priority;
    final turn = ++_turn;
    try {
      await _ensureReady(rate, volume);
      await _tts.setLanguage(lang.bcpCode);
      if (turn == _turn) await _tts.speak(text);
    } catch (_) {
    } finally {
      if (turn == _turn) {
        _speaking = false;
        _currentPriority = null;
      }
    }
  }

  Future<void> stop() async {
    _turn++;
    _speaking = false;
    _currentPriority = null;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
