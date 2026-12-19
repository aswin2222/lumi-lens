import 'package:flutter/services.dart';

import 'visionguard_models.dart';

/// Distinct, non-overlapping haptic alert patterns using Android Vibrator.
class HapticFeedbackService {
  static const _channel = MethodChannel('lens_vaani/visionguard');

  int _lastTriggerMs = 0;
  VgPriority _lastPriority = VgPriority.general;

  Future<void> trigger(
    VgVibrationPattern pattern, {
    required bool enabled,
    VgPriority priority = VgPriority.general,
  }) async {
    if (!enabled && pattern != VgVibrationPattern.stop) return;
    if (pattern == VgVibrationPattern.stop) {
      try {
        await _channel.invokeMethod<void>('vibratePattern', {'pattern': 'stop'});
      } catch (_) {}
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final minGap = priority == VgPriority.critical ? 650 : 1200;
    if (now - _lastTriggerMs < minGap && priority.index >= _lastPriority.index) {
      return;
    }
    _lastTriggerMs = now;
    _lastPriority = priority;
    try {
      await _channel.invokeMethod<void>('vibratePattern', {'pattern': pattern.name});
    } catch (_) {}
  }

  Future<void> stop() => trigger(VgVibrationPattern.stop, enabled: false);
}
