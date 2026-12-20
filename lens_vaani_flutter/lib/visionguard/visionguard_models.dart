import 'dart:ui';

enum VgState { stopped, running, paused, unavailable }

enum VgPerformanceMode {
  batterySaver('Battery Saver', 'Lower FPS & resolution for longer battery', 2, 450),
  balanced('Balanced', 'Adaptive FPS for everyday Android phones', 5, 220),
  highPerformance('High Performance', 'Faster frame analysis when resources allow', 10, 100);

  const VgPerformanceMode(this.title, this.subtitle, this.targetFps, this.minIntervalMs);
  final String title;
  final String subtitle;
  final int targetFps;
  final int minIntervalMs;
}

enum VgFlashMode {
  automatic('Automatic'),
  alwaysOn('Always On'),
  off('Off');

  const VgFlashMode(this.label);
  final String label;
}

enum VgZone { left, center, right }

enum VgProximity {
  distant('Distant'),
  approaching('Approaching'),
  nearby('Nearby'),
  immediateHazard('Immediate potential hazard'),
  unknown('Unknown');

  const VgProximity(this.label);
  final String label;
}

enum VgRiskLevel {
  normalAwareness('Normal awareness'),
  potentialObstruction('Potential obstruction'),
  immediatePotentialHazard('Immediate potential hazard'),
  detectionUnavailable('Detection unavailable');

  const VgRiskLevel(this.label);
  final String label;
}

enum VgPriority { critical, high, general, system }

enum VgVibrationPattern { awareness, approaching, hazard, unavailable, stop }

enum VgLang {
  en('English', 'en-IN'),
  te('తెలుగు', 'te-IN'),
  hi('हिन्दी', 'hi-IN'),
  ta('தமிழ்', 'ta-IN'),
  kn('ಕನ್ನಡ', 'kn-IN'),
  ml('മലയാളം', 'ml-IN');

  const VgLang(this.label, this.bcpCode);
  final String label;
  final String bcpCode;
}

class VgDetectedObstacle {
  const VgDetectedObstacle({
    required this.trackingId,
    required this.label,
    required this.identityReliable,
    required this.existenceConfidence,
    required this.identityConfidence,
    required this.confirmedFrames,
    required this.normRect,
    required this.zone,
    required this.proximity,
    required this.areaRatio,
    this.approaching = false,
  });

  final int trackingId;
  final String label;
  final bool identityReliable;
  final double existenceConfidence;
  final double identityConfidence;
  final int confirmedFrames;
  final Rect normRect;
  final VgZone zone;
  final VgProximity proximity;
  final double areaRatio;
  final bool approaching;
}

class VgSuppressedDetection {
  const VgSuppressedDetection({
    required this.label,
    required this.confidence,
    required this.reason,
  });

  final String label;
  final double confidence;
  final String reason;
}

enum VgSurfaceHazardKind {
  limitedGroundVisibility,
}

class VgSurfaceHazard {
  const VgSurfaceHazard({
    required this.kind,
    required this.confidence,
    required this.zone,
  });

  final VgSurfaceHazardKind kind;
  final double confidence;
  final VgZone zone;
}

class VgHazardAlert {
  const VgHazardAlert({
    required this.dedupeKey,
    required this.messageKey,
    required this.priority,
    required this.riskLevel,
    required this.vibration,
    required this.reason,
    this.detectedObject = '',
    this.trackingId,
    this.confirmedFrames = 0,
    this.zone,
    this.proximity = VgProximity.unknown,
    this.confidence = 0,
    this.identityConfidence = 0,
    this.text,
  });

  /// The exact words to say, when they are not one of the fixed messages.
  final String? text;
  final String dedupeKey;
  final String messageKey;
  final VgPriority priority;
  final VgRiskLevel riskLevel;
  final VgVibrationPattern vibration;
  final String reason;
  final String detectedObject;
  final int? trackingId;
  final int confirmedFrames;
  final VgZone? zone;
  final VgProximity proximity;
  final double confidence;
  final double identityConfidence;
}

class VgHardwareCaps {
  const VgHardwareCaps({
    this.hasFlash = false,
    this.hasVibrator = false,
    this.hasLightSensor = false,
    this.hasAccelerometer = false,
    this.arCoreDepthSupported = false,
  });

  final bool hasFlash;
  final bool hasVibrator;
  final bool hasLightSensor;
  final bool hasAccelerometer;
  final bool arCoreDepthSupported;
}

class VgDiagnosticsSnapshot {
  const VgDiagnosticsSnapshot({
    this.cameraStatus = 'Idle',
    this.modelInitStatus = 'Ready',
    this.activeCvModel = 'ML Kit ObjectDetector (Stream)',
    this.modelSizeLabel = 'Bundled (~18 MB ML Kit)',
    this.activeBackend = 'CPU / NNAPI (ML Kit)',
    this.inferenceLatencyMs = 0,
    this.processedFps = 0,
    this.detectedObjectCount = 0,
    this.surfaceStatus = 'Pothole/drain/step models: Not installed (disabled)',
    this.depthStatus = 'Unavailable (relative bbox proximity only)',
    this.depthConfidence = 'N/A',
    this.orientationLabel = 'Portrait',
    this.ambientBrightnessLabel = 'Unknown',
    this.flashlightStatus = 'Off',
    this.offlineVoiceAvailable = false,
    this.memoryMb,
    this.thermalLabel = 'Nominal',
    this.selectedObject = '-',
    this.selectedConfidence = 0,
    this.selectedTrackingId,
    this.selectedConfirmedFrames = 0,
    this.selectedDirection = '-',
    this.selectedProximity = 'Unknown',
    this.selectedRiskLevel = 'Normal awareness',
    this.selectedVoiceMessage = '-',
    this.selectedReason = '-',
    this.suppressedDetections = const [],
    this.recentErrors = const [],
  });

  final String cameraStatus;
  final String modelInitStatus;
  final String activeCvModel;
  final String modelSizeLabel;
  final String activeBackend;
  final int inferenceLatencyMs;
  final double processedFps;
  final int detectedObjectCount;
  final String surfaceStatus;
  final String depthStatus;
  final String depthConfidence;
  final String orientationLabel;
  final String ambientBrightnessLabel;
  final String flashlightStatus;
  final bool offlineVoiceAvailable;
  final double? memoryMb;
  final String thermalLabel;
  final String selectedObject;
  final double selectedConfidence;
  final int? selectedTrackingId;
  final int selectedConfirmedFrames;
  final String selectedDirection;
  final String selectedProximity;
  final String selectedRiskLevel;
  final String selectedVoiceMessage;
  final String selectedReason;
  final List<VgSuppressedDetection> suppressedDetections;
  final List<String> recentErrors;
}
