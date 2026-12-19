import 'dart:ui';

import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

import 'temporal_verification_engine.dart';
import 'visionguard_models.dart';

/// On-device ML Kit multi-object detector wrapped with multi-frame temporal
/// verification, IoU duplicate suppression, and identity/existence confidence.
class ObjectDetectionService {
  ObjectDetectionService({TemporalVerificationEngine? verifier})
      : _verifier = verifier ?? TemporalVerificationEngine();

  final TemporalVerificationEngine _verifier;
  ObjectDetector? _detector;

  Future<void> ensureInitialized() async {
    _detector ??= ObjectDetector(
      options: ObjectDetectorOptions(
        mode: DetectionMode.stream,
        classifyObjects: true,
        multipleObjects: true,
      ),
    );
  }

  Future<({List<VgDetectedObstacle> confirmed, List<VgSuppressedDetection> suppressed})>
      process(
    InputImage image, {
    required Size imageSize,
    required int nowMs,
    bool lowLight = false,
  }) async {
    await ensureInitialized();
    final raw = await _detector!.processImage(image);
    final w = imageSize.width <= 0 ? 1.0 : imageSize.width;
    final h = imageSize.height <= 0 ? 1.0 : imageSize.height;

    final candidates = <RawDetectionCandidate>[];
    for (final obj in raw) {
      final r = obj.boundingBox;
      final norm = Rect.fromLTRB(
        (r.left / w).clamp(0.0, 1.0),
        (r.top / h).clamp(0.0, 1.0),
        (r.right / w).clamp(0.0, 1.0),
        (r.bottom / h).clamp(0.0, 1.0),
      );
      final topLabel = obj.labels.isNotEmpty
          ? obj.labels.reduce((a, b) => a.confidence >= b.confidence ? a : b)
          : null;
      candidates.add(RawDetectionCandidate(
        normRect: norm,
        label: topLabel?.text.isNotEmpty == true ? topLabel!.text : 'Obstacle',
        labelConfidence: topLabel?.confidence ?? 0.40,
        trackingId: obj.trackingId,
      ));
    }

    return _verifier.update(candidates, nowMs: nowMs, lowLight: lowLight);
  }

  Future<void> dispose() async {
    await _detector?.close();
    _detector = null;
    _verifier.reset();
  }
}
