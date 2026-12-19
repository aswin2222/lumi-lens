import 'visionguard_models.dart';

/// Risk-based, confidence-gated hazard assessment engine.
///
/// Classifies situations into:
/// - `detectionUnavailable`
/// - `immediatePotentialHazard`
/// - `potentialObstruction`
/// - `normalAwareness`
///
/// Never treats distant objects as immediate danger and never announces
/// unsupported hazard classes.
class HazardAssessmentService {
  const HazardAssessmentService();

  List<VgHazardAlert> assess({
    required List<VgDetectedObstacle> obstacles,
    required List<VgSurfaceHazard> surfaceHazards,
    required bool cameraBlocked,
    required bool unsuitableOrientation,
    required bool visibilityLimited,
  }) {
    final alerts = <VgHazardAlert>[];

    if (cameraBlocked) {
      alerts.add(const VgHazardAlert(
        dedupeKey: 'cameraBlocked',
        messageKey: 'cameraBlocked',
        priority: VgPriority.critical,
        riskLevel: VgRiskLevel.detectionUnavailable,
        vibration: VgVibrationPattern.unavailable,
        reason: 'Sustained near-zero luminance & variance (camera covered)',
      ));
      return alerts;
    }

    if (unsuitableOrientation) {
      alerts.add(const VgHazardAlert(
        dedupeKey: 'unsuitableOrientation',
        messageKey: 'unsuitableOrientation',
        priority: VgPriority.system,
        riskLevel: VgRiskLevel.detectionUnavailable,
        vibration: VgVibrationPattern.awareness,
        reason: 'Device pitch outside upright forward-facing range',
      ));
    }

    // Immediate potential hazard: confirmed nearby center obstacle.
    final centerImmediate = obstacles.where(
      (o) =>
          o.zone == VgZone.center &&
          o.proximity == VgProximity.immediateHazard &&
          o.existenceConfidence >= 0.65,
    );
    if (centerImmediate.isNotEmpty) {
      final top = centerImmediate.first;
      alerts.add(VgHazardAlert(
        dedupeKey: 'immediate_${top.trackingId}',
        messageKey: 'immediateHazard',
        priority: VgPriority.critical,
        riskLevel: VgRiskLevel.immediatePotentialHazard,
        vibration: VgVibrationPattern.hazard,
        reason: 'Confirmed center obstacle (${top.confirmedFrames} frames, area ${(top.areaRatio * 100).round()}%)',
        detectedObject: top.label,
        trackingId: top.trackingId,
        confirmedFrames: top.confirmedFrames,
        zone: VgZone.center,
        proximity: VgProximity.immediateHazard,
        confidence: top.existenceConfidence,
        identityConfidence: top.identityConfidence,
      ));
    }

    for (final h in surfaceHazards) {
      if (h.kind == VgSurfaceHazardKind.limitedGroundVisibility) {
        alerts.add(VgHazardAlert(
          dedupeKey: 'groundLimited',
          messageKey: 'groundLimited',
          priority: VgPriority.system,
          riskLevel: VgRiskLevel.detectionUnavailable,
          vibration: VgVibrationPattern.awareness,
          reason: 'Low ambient luminance without torch illumination',
          zone: h.zone,
          confidence: h.confidence,
        ));
      }
    }

    final leftBlocked = obstacles.any((o) =>
        o.zone == VgZone.left &&
        (o.proximity == VgProximity.nearby ||
            o.proximity == VgProximity.immediateHazard));
    final rightBlocked = obstacles.any((o) =>
        o.zone == VgZone.right &&
        (o.proximity == VgProximity.nearby ||
            o.proximity == VgProximity.immediateHazard));
    final centerBlocked = obstacles.any((o) =>
        o.zone == VgZone.center &&
        (o.proximity == VgProximity.nearby ||
            o.proximity == VgProximity.immediateHazard ||
            o.proximity == VgProximity.approaching));

    if (leftBlocked && rightBlocked) {
      alerts.add(const VgHazardAlert(
        dedupeKey: 'bothSidesBlocked',
        messageKey: 'bothSidesBlocked',
        priority: VgPriority.high,
        riskLevel: VgRiskLevel.immediatePotentialHazard,
        vibration: VgVibrationPattern.hazard,
        reason: 'Confirmed nearby obstacles in both left and right zones',
      ));
    } else if (centerBlocked && !leftBlocked && alerts.isEmpty) {
      final top = obstacles.firstWhere((o) => o.zone == VgZone.center);
      alerts.add(VgHazardAlert(
        dedupeKey: 'leftMoreOpen_${top.trackingId}',
        messageKey: 'leftMoreOpen',
        priority: VgPriority.high,
        riskLevel: VgRiskLevel.potentialObstruction,
        vibration: VgVibrationPattern.approaching,
        reason: 'Center obstructed; left zone has no confirmed nearby obstacles',
        detectedObject: top.label,
        trackingId: top.trackingId,
        confirmedFrames: top.confirmedFrames,
        zone: VgZone.center,
        proximity: top.proximity,
        confidence: top.existenceConfidence,
        identityConfidence: top.identityConfidence,
      ));
    } else if (centerBlocked && !rightBlocked && alerts.isEmpty) {
      final top = obstacles.firstWhere((o) => o.zone == VgZone.center);
      alerts.add(VgHazardAlert(
        dedupeKey: 'rightMoreOpen_${top.trackingId}',
        messageKey: 'rightMoreOpen',
        priority: VgPriority.high,
        riskLevel: VgRiskLevel.potentialObstruction,
        vibration: VgVibrationPattern.approaching,
        reason: 'Center obstructed; right zone has no confirmed nearby obstacles',
        detectedObject: top.label,
        trackingId: top.trackingId,
        confirmedFrames: top.confirmedFrames,
        zone: VgZone.center,
        proximity: top.proximity,
        confidence: top.existenceConfidence,
        identityConfidence: top.identityConfidence,
      ));
    } else if (alerts.isEmpty) {
      for (final o in obstacles.take(2)) {
        // Distant stationary obstacles are never announced as urgent hazards.
        if (o.proximity == VgProximity.distant && !o.approaching) continue;
        final String key;
        final VgRiskLevel risk;
        if (o.approaching && o.zone == VgZone.left) {
          key = 'approachingLeft';
          risk = VgRiskLevel.potentialObstruction;
        } else if (o.approaching && o.zone == VgZone.right) {
          key = 'approachingRight';
          risk = VgRiskLevel.potentialObstruction;
        } else {
          key = switch (o.zone) {
            VgZone.left => 'obstacleLeft',
            VgZone.center => 'obstacleCenter',
            VgZone.right => 'obstacleRight',
          };
          risk = o.zone == VgZone.center
              ? VgRiskLevel.potentialObstruction
              : VgRiskLevel.normalAwareness;
        }
        alerts.add(VgHazardAlert(
          dedupeKey: '${key}_${o.trackingId}',
          messageKey: key,
          priority: o.approaching ? VgPriority.high : VgPriority.general,
          riskLevel: risk,
          vibration: o.approaching
              ? VgVibrationPattern.approaching
              : VgVibrationPattern.awareness,
          reason:
              'Confirmed ${o.label} (${o.confirmedFrames} frames, zone=${o.zone.name}, prox=${o.proximity.label})',
          detectedObject: o.label,
          trackingId: o.trackingId,
          confirmedFrames: o.confirmedFrames,
          zone: o.zone,
          proximity: o.proximity,
          confidence: o.existenceConfidence,
          identityConfidence: o.identityConfidence,
        ));
      }
    }

    if (visibilityLimited && !cameraBlocked && alerts.isEmpty) {
      alerts.add(const VgHazardAlert(
        dedupeKey: 'visibilityLimited',
        messageKey: 'visibilityLimited',
        priority: VgPriority.system,
        riskLevel: VgRiskLevel.detectionUnavailable,
        vibration: VgVibrationPattern.awareness,
        reason: 'Low light with flashlight unavailable or disabled',
      ));
    }

    alerts.sort((a, b) => a.priority.index.compareTo(b.priority.index));
    return alerts;
  }
}
