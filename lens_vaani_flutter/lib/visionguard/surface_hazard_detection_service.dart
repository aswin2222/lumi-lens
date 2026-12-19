import 'visionguard_models.dart';

/// Surface hazard capability gate.
///
/// Unvalidated luminance/edge heuristics (which misclassified shadows, black
/// floor tiles, and striped mats as potholes or steps) have been removed.
/// Pothole, open-drain, and staircase surface classification remains disabled
/// until a trained, validated `.tflite` surface-hazard model is installed.
class SurfaceHazardDetectionService {
  bool get hasTrainedHazardModel => false;

  List<VgSurfaceHazard> evaluate({required bool isLowLight}) {
    if (isLowLight) {
      return const [
        VgSurfaceHazard(
          kind: VgSurfaceHazardKind.limitedGroundVisibility,
          confidence: 0.75,
          zone: VgZone.center,
        ),
      ];
    }
    return const [];
  }

  void reset() {}
}
