import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

import '../ai/device_capabilities.dart';
import 'ambient_light_service.dart';
import 'haptic_feedback_service.dart';
import 'hazard_assessment_service.dart';
import 'object_detection_service.dart';
import 'offline_voice_guidance_service.dart';
import 'surface_hazard_detection_service.dart';
import 'visionguard_messages.dart';
import 'visionguard_models.dart';
import 'visionguard_settings_service.dart';

/// Coordinates camera lifecycle, on-device CV, surface hazard analysis,
/// sensors, flashlight automation, offline voice, haptics, and safety monitors.
class VisionGuardController extends ChangeNotifier {
  VisionGuardController({
    VisionGuardSettingsService? settings,
    ObjectDetectionService? objectDetector,
    SurfaceHazardDetectionService? surfaceDetector,
    HazardAssessmentService? assessor,
    AmbientLightService? ambientLight,
    FlashlightController? flashlight,
    OfflineVoiceGuidanceService? voice,
    HapticFeedbackService? haptics,
    DeviceCapabilityService? capabilities,
  })  : settings = settings ?? VisionGuardSettingsService(),
        _objectDetector = objectDetector ?? ObjectDetectionService(),
        _surfaceDetector = surfaceDetector ?? SurfaceHazardDetectionService(),
        _assessor = assessor ?? const HazardAssessmentService(),
        _ambientLight = ambientLight ?? AmbientLightService(),
        _flashlight = flashlight ?? FlashlightController(),
        voice = voice ?? OfflineVoiceGuidanceService(),
        haptics = haptics ?? HapticFeedbackService(),
        _capabilities = capabilities ?? const DeviceCapabilityService();

  static const _channel = MethodChannel('lens_vaani/visionguard');

  final VisionGuardSettingsService settings;
  final ObjectDetectionService _objectDetector;
  final SurfaceHazardDetectionService _surfaceDetector;
  final HazardAssessmentService _assessor;
  final AmbientLightService _ambientLight;
  final FlashlightController _flashlight;
  final OfflineVoiceGuidanceService voice;
  final HapticFeedbackService haptics;
  final DeviceCapabilityService _capabilities;

  VgState state = VgState.stopped;
  VgHardwareCaps hardwareCaps = const VgHardwareCaps();
  VgDiagnosticsSnapshot diagnostics = const VgDiagnosticsSnapshot();
  List<VgDetectedObstacle> obstacles = const [];
  List<VgSurfaceHazard> surfaceHazards = const [];
  List<VgHazardAlert> activeAlerts = const [];
  String statusBanner = 'Ready';
  String? lastError;

  CameraController? _camera;
  CameraController? get camera => _camera;
  int _sensorOrientation = 90;

  bool _starting = false;
  bool _processingFrame = false;
  int _lastProcessedAtMs = 0;
  int _frameCountWindow = 0;
  int _fpsWindowStartMs = 0;
  double _measuredFps = 0;
  int _lastMetricsPollMs = 0;
  DeviceMetrics _lastDeviceMetrics = const DeviceMetrics();
  final List<String> _recentErrors = [];

  Future<void> init() async {
    await settings.load();
    await _loadHardwareCaps();
    final voiceOk = await voice.hasOfflineVoice(settings.lang);
    diagnostics = VgDiagnosticsSnapshot(
      offlineVoiceAvailable: voiceOk,
      flashlightStatus: hardwareCaps.hasFlash ? 'Off' : 'Unavailable',
    );
    notifyListeners();
  }

  Future<void> _loadHardwareCaps() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getHardwareCapabilities');
      if (raw != null) {
        hardwareCaps = VgHardwareCaps(
          hasFlash: raw['hasFlash'] as bool? ?? false,
          hasVibrator: raw['hasVibrator'] as bool? ?? false,
          hasLightSensor: raw['hasLightSensor'] as bool? ?? false,
          hasAccelerometer: raw['hasAccelerometer'] as bool? ?? false,
          arCoreDepthSupported: raw['arCoreDepthSupported'] as bool? ?? false,
        );
      }
    } catch (_) {}
  }

  void _recordError(String msg) {
    lastError = msg;
    _recentErrors.add(msg);
    if (_recentErrors.length > 5) _recentErrors.removeAt(0);
  }

  Future<void> start() async {
    if (_starting || state == VgState.running) return;
    if (state == VgState.paused && _camera != null && _camera!.value.isInitialized) {
      state = VgState.running;
      statusBanner = VisionGuardMessages.get('started', settings.lang);
      notifyListeners();
      unawaited(voice.announceKey(
        'started',
        lang: settings.lang,
        priority: VgPriority.system,
        rate: settings.speechRate,
        volume: settings.speechVolume,
      ));
      return;
    }

    _starting = true;
    statusBanner = 'Starting camera…';
    lastError = null;
    notifyListeners();

    try {
      await _objectDetector.ensureInitialized();
      final all = await availableCameras();
      final rear = all
          .where((c) => c.lensDirection == CameraLensDirection.back)
          .firstOrNull;
      if (rear == null) {
        state = VgState.unavailable;
        statusBanner = VisionGuardMessages.get('unavailable', settings.lang);
        _recordError('No rear camera available on this device.');
        await haptics.trigger(
          VgVibrationPattern.unavailable,
          enabled: settings.vibrationEnabled,
          priority: VgPriority.critical,
        );
        await voice.announceKey(
          'unavailable',
          lang: settings.lang,
          priority: VgPriority.critical,
          rate: settings.speechRate,
          volume: settings.speechVolume,
        );
        return;
      }

      _sensorOrientation = rear.sensorOrientation;
      final preset = settings.performanceMode == VgPerformanceMode.batterySaver
          ? ResolutionPreset.low
          : ResolutionPreset.medium;

      final ctrl = CameraController(
        rear,
        preset,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await ctrl.initialize();
      await ctrl.lockCaptureOrientation(DeviceOrientation.portraitUp);

      _camera = ctrl;
      _ambientLight.reset();
      _surfaceDetector.reset();
      _fpsWindowStartMs = DateTime.now().millisecondsSinceEpoch;
      _frameCountWindow = 0;

      try {
        await _channel.invokeMethod<void>('startSensors');
      } catch (_) {}

      await ctrl.startImageStream(_onCameraFrame);
      state = VgState.running;
      statusBanner = VisionGuardMessages.get('started', settings.lang);
      notifyListeners();

      unawaited(voice.announceKey(
        'started',
        lang: settings.lang,
        priority: VgPriority.system,
        rate: settings.speechRate,
        volume: settings.speechVolume,
      ));
    } catch (e) {
      state = VgState.unavailable;
      _recordError('Camera start failed: $e');
      statusBanner = VisionGuardMessages.get('unavailable', settings.lang);
      await _releaseCamera();
      await haptics.trigger(
        VgVibrationPattern.unavailable,
        enabled: settings.vibrationEnabled,
        priority: VgPriority.critical,
      );
      await voice.announceKey(
        'unavailable',
        lang: settings.lang,
        priority: VgPriority.critical,
        rate: settings.speechRate,
        volume: settings.speechVolume,
      );
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (state != VgState.running) return;
    state = VgState.paused;
    await _flashlight.turnOff(_camera);
    await voice.stop();
    await haptics.stop();
    statusBanner = VisionGuardMessages.get('paused', settings.lang);
    notifyListeners();
    unawaited(voice.announceKey(
      'paused',
      lang: settings.lang,
      priority: VgPriority.system,
      rate: settings.speechRate,
      volume: settings.speechVolume,
    ));
  }

  Future<void> stop({bool silent = false}) async {
    state = VgState.stopped;
    obstacles = const [];
    surfaceHazards = const [];
    activeAlerts = const [];
    await _releaseCamera();
    await _objectDetector.dispose();
    await haptics.stop();
    await voice.stop();
    try {
      await _channel.invokeMethod<void>('stopSensors');
    } catch (_) {}
    statusBanner = VisionGuardMessages.get('stopped', settings.lang);
    notifyListeners();
    if (!silent) {
      unawaited(voice.announceKey(
        'stopped',
        lang: settings.lang,
        priority: VgPriority.system,
        rate: settings.speechRate,
        volume: settings.speechVolume,
      ));
    }
  }

  Future<void> _releaseCamera() async {
    final c = _camera;
    _camera = null;
    if (c != null) {
      await _flashlight.turnOff(c);
      try {
        if (c.value.isStreamingImages) {
          await c.stopImageStream();
        }
      } catch (_) {}
      try {
        await c.dispose();
      } catch (_) {}
    }
  }

  Future<void> setFlashMode(VgFlashMode mode) async {
    await settings.setFlashMode(mode);
    if (_camera != null && state == VgState.running) {
      await _flashlight.apply(
        camera: _camera,
        mode: mode,
        autoDarknessRecommended: _ambientLight.isDark,
        hasFlashHardware: hardwareCaps.hasFlash,
        thermalOrBatteryBlocked: _isThermalOrBatteryBlocked(),
      );
      notifyListeners();
    }
  }

  bool _isThermalOrBatteryBlocked() =>
      _lastDeviceMetrics.thermalStatus >= 3 ||
      (_lastDeviceMetrics.batteryPct != null && _lastDeviceMetrics.batteryPct! <= 10);

  void _onCameraFrame(CameraImage image) {
    if (state != VgState.running || _processingFrame) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    var minInterval = settings.performanceMode.minIntervalMs;
    if (_lastDeviceMetrics.thermalStatus >= 3 || _lastDeviceMetrics.lowMemory) {
      minInterval = minInterval < 450 ? 450 : minInterval;
    }
    if (now - _lastProcessedAtMs < minInterval) return;

    _processingFrame = true;
    _lastProcessedAtMs = now;
    unawaited(_processFrame(image, now));
  }

  Future<void> _processFrame(CameraImage image, int startedAtMs) async {
    final sw = Stopwatch()..start();
    try {
      // Poll device sensors & metrics at most once every 2s.
      double? lux;
      double? pitchDeg;
      if (startedAtMs - _lastMetricsPollMs > 2000) {
        _lastMetricsPollMs = startedAtMs;
        _lastDeviceMetrics = await _capabilities.readMetrics();
      }
      try {
        final snap = await _channel.invokeMapMethod<String, dynamic>('getSensorSnapshot');
        lux = (snap?['lux'] as num?)?.toDouble();
        pitchDeg = (snap?['pitchDeg'] as num?)?.toDouble();
      } catch (_) {}

      final yPlane = image.planes.first;
      final lightReading = _ambientLight.analyzeYPlane(
        yPlane.bytes,
        image.width,
        image.height,
        yPlane.bytesPerRow,
        lux: lux,
      );
      final lightState = _ambientLight.update(
        lightReading,
        torchCurrentlyOn: _flashlight.isOn,
      );

      final wasTorchOn = _flashlight.isOn;
      final torchNow = await _flashlight.apply(
        camera: _camera,
        mode: settings.flashMode,
        autoDarknessRecommended: lightState.torchRecommended,
        hasFlashHardware: hardwareCaps.hasFlash,
        thermalOrBatteryBlocked: _isThermalOrBatteryBlocked(),
      );
      if (!wasTorchOn &&
          torchNow &&
          settings.flashMode == VgFlashMode.automatic) {
        unawaited(voice.announceKey(
          'lowLightTorchOn',
          lang: settings.lang,
          priority: VgPriority.system,
          rate: settings.speechRate,
          volume: settings.speechVolume,
        ));
      }

      // Build ML Kit InputImage.
      final rotation = InputImageRotationValue.fromRawValue(_sensorOrientation) ??
          InputImageRotation.rotation90deg;
      final format = InputImageFormatValue.fromRawValue(image.format.raw) ??
          (Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888);

      final allBytes = WriteBuffer();
      for (final p in image.planes) {
        allBytes.putUint8List(p.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: yPlane.bytesPerRow,
        ),
      );

      final rawWidth = (rotation == InputImageRotation.rotation90deg ||
              rotation == InputImageRotation.rotation270deg)
          ? image.height.toDouble()
          : image.width.toDouble();
      final rawHeight = (rotation == InputImageRotation.rotation90deg ||
              rotation == InputImageRotation.rotation270deg)
          ? image.width.toDouble()
          : image.height.toDouble();

      final visibilityLimited =
          lightState.torchRecommended && !torchNow && !lightState.cameraBlocked;

      final detectionResult = await _objectDetector.process(
        inputImage,
        imageSize: Size(rawWidth, rawHeight),
        nowMs: startedAtMs,
        lowLight: visibilityLimited,
      );
      final detected = detectionResult.confirmed;
      final suppressed = detectionResult.suppressed;

      final surface = _surfaceDetector.evaluate(isLowLight: visibilityLimited);

      final unsuitableOrientation =
          pitchDeg != null && (pitchDeg > 42 || pitchDeg < -82);

      final alerts = _assessor.assess(
        obstacles: detected,
        surfaceHazards: surface,
        cameraBlocked: lightState.cameraBlocked,
        unsuitableOrientation: unsuitableOrientation,
        visibilityLimited: visibilityLimited,
      );

      if (state != VgState.running) return;
      obstacles = detected;
      surfaceHazards = surface;
      activeAlerts = alerts;

      final top = alerts.isNotEmpty ? alerts.first : null;
      final spokenMsg = top != null
          ? VisionGuardMessages.get(top.messageKey, settings.lang)
          : 'Monitoring surroundings…';

      if (top != null) {
        statusBanner = spokenMsg;
        unawaited(haptics.trigger(
          top.vibration,
          enabled: settings.vibrationEnabled,
          priority: top.priority,
        ));
        unawaited(voice.announceKey(
          top.messageKey,
          lang: settings.lang,
          priority: top.priority,
          rate: settings.speechRate,
          volume: settings.speechVolume,
          dedupeKey: top.dedupeKey,
          cooldownMs: settings.cooldownMs,
        ));
      } else {
        statusBanner = 'Monitoring surroundings…';
      }

      sw.stop();
      _frameCountWindow++;
      final elapsedWin = startedAtMs - _fpsWindowStartMs;
      if (elapsedWin >= 1000) {
        _measuredFps = (_frameCountWindow * 1000.0) / elapsedWin;
        _frameCountWindow = 0;
        _fpsWindowStartMs = startedAtMs;
      }

      diagnostics = VgDiagnosticsSnapshot(
        cameraStatus: 'Streaming (${image.width}x${image.height})',
        modelInitStatus: 'Initialized',
        inferenceLatencyMs: sw.elapsedMilliseconds,
        processedFps: _measuredFps,
        detectedObjectCount: detected.length,
        surfaceStatus: _surfaceDetector.hasTrainedHazardModel
            ? 'Trained hazard model active'
            : 'Pothole/drain/step models: Not installed (disabled)',
        depthStatus: hardwareCaps.arCoreDepthSupported
            ? 'ARCore Depth'
            : 'Unavailable (relative bbox proximity only)',
        depthConfidence: hardwareCaps.arCoreDepthSupported ? 'Measured' : 'Unavailable',
        orientationLabel: unsuitableOrientation
            ? 'Unsuitable (${pitchDeg.toStringAsFixed(0)}°)'
            : 'Portrait upright',
        ambientBrightnessLabel:
            'Luma ${lightReading.meanLuma.toStringAsFixed(0)}'
            '${lux != null ? " • ${lux.toStringAsFixed(0)} lux" : ""}',
        flashlightStatus: _flashlight.isOn
            ? 'On (${settings.flashMode.label})'
            : (hardwareCaps.hasFlash ? 'Off' : 'Unavailable'),
        offlineVoiceAvailable: await voice.hasOfflineVoice(settings.lang),
        memoryMb: _lastDeviceMetrics.pssMb,
        thermalLabel: _lastDeviceMetrics.thermalLabel,
        selectedObject: top?.detectedObject.isNotEmpty == true ? top!.detectedObject : '-',
        selectedConfidence: top?.confidence ?? 0,
        selectedTrackingId: top?.trackingId,
        selectedConfirmedFrames: top?.confirmedFrames ?? 0,
        selectedDirection: top?.zone?.name ?? '-',
        selectedProximity: top?.proximity.label ?? 'Unknown',
        selectedRiskLevel: top?.riskLevel.label ?? 'Normal awareness',
        selectedVoiceMessage: spokenMsg,
        selectedReason: top?.reason ?? '-',
        suppressedDetections: suppressed.take(4).toList(),
        recentErrors: List.unmodifiable(_recentErrors),
      );
      notifyListeners();
    } catch (e) {
      _recordError('Frame error: $e');
    } finally {
      _processingFrame = false;
    }
  }

  /// Runs an offline synthetic-buffer benchmark for diagnostics when camera is idle.
  Future<String> runOfflineBenchmark() async {
    final sw = Stopwatch()..start();
    final buf = Uint8List(320 * 240);
    for (var i = 0; i < buf.length; i++) {
      buf[i] = (i % 255);
    }
    _ambientLight.analyzeYPlane(buf, 320, 240, 320);
    _surfaceDetector.evaluate(isLowLight: false);
    sw.stop();
    _lastDeviceMetrics = await _capabilities.readMetrics();
    notifyListeners();
    return 'Y-plane + ROI hazard benchmark: ${sw.elapsedMilliseconds} ms '
        '(PSS: ${_lastDeviceMetrics.pssMb?.toStringAsFixed(1) ?? "-"} MB, '
        'Thermal: ${_lastDeviceMetrics.thermalLabel})';
  }

  @override
  void dispose() {
    unawaited(stop(silent: true));
    super.dispose();
  }
}
