import 'visionguard_models.dart';

/// Surface hazard capability gate.
///
/// Only used when the trained models in guard_eyes.dart cannot start on a phone.
/// Potholes, manholes, stairs and water are found there. This fallback knows
/// none of them, so it only reports that the ground cannot be seen.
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
