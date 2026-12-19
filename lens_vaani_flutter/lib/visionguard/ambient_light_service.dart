import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';

import 'visionguard_models.dart';

class AmbientLightReading {
  const AmbientLightReading({
    required this.meanLuma,
    required this.stdDevLuma,
    this.lux,
  });

  final double meanLuma;
  final double stdDevLuma;
  final double? lux;

  bool get isCameraBlocked => meanLuma < 10.0 && stdDevLuma < 10.0;
}

/// Evaluates frame luminance & ambient lux with hysteresis to prevent torch flicker.
class AmbientLightService {
  static const double _darkLumaThreshold = 38.0;
  static const double _brightLumaThreshold = 78.0;
  static const double _torchSelfLumaOffset = 28.0;
  static const int _sustainFrames = 4;

  int _darkStreak = 0;
  int _brightStreak = 0;
  int _blockedStreak = 0;
  bool isDark = false;
  bool isCameraBlocked = false;
  AmbientLightReading? lastReading;

  AmbientLightReading analyzeYPlane(
    Uint8List yBytes,
    int width,
    int height,
    int rowStride, {
    double? lux,
  }) {
    final stepX = math.max(1, width ~/ 32);
    final stepY = math.max(1, height ~/ 24);
    var sum = 0.0;
    var sumSq = 0.0;
    var count = 0;

    for (var y = 0; y < height; y += stepY) {
      final rowOffset = y * rowStride;
      for (var x = 0; x < width; x += stepX) {
        final idx = rowOffset + x;
        if (idx < yBytes.length) {
          final v = yBytes[idx].toDouble();
          sum += v;
          sumSq += v * v;
          count++;
        }
      }
    }

    final mean = count > 0 ? sum / count : 0.0;
    final variance = count > 0 ? math.max(0.0, (sumSq / count) - (mean * mean)) : 0.0;
    final reading = AmbientLightReading(
      meanLuma: mean,
      stdDevLuma: math.sqrt(variance),
      lux: lux,
    );
    lastReading = reading;
    return reading;
  }

  /// Updates darkness & camera-blocked states with hysteresis.
  ({bool torchRecommended, bool cameraBlocked}) update(
    AmbientLightReading reading, {
    required bool torchCurrentlyOn,
  }) {
    if (reading.isCameraBlocked) {
      _blockedStreak++;
    } else {
      _blockedStreak = 0;
    }
    isCameraBlocked = _blockedStreak >= _sustainFrames;

    final effectiveBrightThreshold = torchCurrentlyOn
        ? _brightLumaThreshold + _torchSelfLumaOffset
        : _brightLumaThreshold;

    final looksDark = reading.meanLuma < _darkLumaThreshold ||
        (reading.lux != null && reading.lux! < 8.0);
    final looksBright = reading.meanLuma > effectiveBrightThreshold &&
        (reading.lux == null || reading.lux! > 25.0);

    if (looksDark && !isCameraBlocked) {
      _darkStreak++;
      _brightStreak = 0;
      if (_darkStreak >= _sustainFrames) isDark = true;
    } else if (looksBright) {
      _brightStreak++;
      _darkStreak = 0;
      if (_brightStreak >= _sustainFrames + 2) isDark = false;
    } else {
      _darkStreak = 0;
      _brightStreak = 0;
    }

    return (torchRecommended: isDark, cameraBlocked: isCameraBlocked);
  }

  void reset() {
    _darkStreak = 0;
    _brightStreak = 0;
    _blockedStreak = 0;
    isDark = false;
    isCameraBlocked = false;
    lastReading = null;
  }
}

/// Safe rear flashlight controller with battery & thermal protection.
class FlashlightController {
  bool isOn = false;
  bool available = true;
  String? lastError;

  Future<bool> apply({
    required CameraController? camera,
    required VgFlashMode mode,
    required bool autoDarknessRecommended,
    required bool hasFlashHardware,
    required bool thermalOrBatteryBlocked,
  }) async {
    available = hasFlashHardware;
    if (!hasFlashHardware || camera == null || !camera.value.isInitialized) {
      isOn = false;
      return false;
    }

    final wantOn = !thermalOrBatteryBlocked &&
        switch (mode) {
          VgFlashMode.alwaysOn => true,
          VgFlashMode.off => false,
          VgFlashMode.automatic => autoDarknessRecommended,
        };

    if (wantOn == isOn) return isOn;

    try {
      await camera.setFlashMode(wantOn ? FlashMode.torch : FlashMode.off);
      isOn = wantOn;
      lastError = null;
    } catch (e) {
      isOn = false;
      lastError = 'Flashlight error: $e';
    }
    return isOn;
  }

  Future<void> turnOff(CameraController? camera) async {
    if (!isOn || camera == null || !camera.value.isInitialized) {
      isOn = false;
      return;
    }
    try {
      await camera.setFlashMode(FlashMode.off);
    } catch (_) {}
    isOn = false;
  }
}
