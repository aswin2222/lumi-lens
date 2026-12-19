import 'dart:math' as math;
import 'dart:ui';

import 'visionguard_models.dart';

class RawDetectionCandidate {
  const RawDetectionCandidate({
    required this.normRect,
    required this.label,
    required this.labelConfidence,
    this.trackingId,
  });

  final Rect normRect;
  final String label;
  final double labelConfidence;
  final int? trackingId;
}

class _TrackState {
  _TrackState({
    required this.trackingId,
    required this.rect,
    required this.areaRatio,
    required this.label,
    required this.smoothedLabelConf,
    required this.lastSeenMs,
  });

  final int trackingId;
  Rect rect;
  double areaRatio;
  double prevAreaRatio = 0;
  String label;
  double smoothedLabelConf;
  int confirmedFrames = 1;
  int consistentLabelFrames = 1;
  int lastSeenMs;
}

/// Multi-frame temporal verification, IoU duplicate suppression, EMA box/confidence
/// smoothing, and separate existence vs. identity confidence scoring.
class TemporalVerificationEngine {
  static const int staleAfterMs = 900;
  static const double duplicateIouThreshold = 0.55;
  static const double matchIouThreshold = 0.35;
  static const double minAreaRatio = 0.025;
  static const double identityConfidenceThreshold = 0.60;
  static const double _emaAlpha = 0.45;

  final Map<int, _TrackState> _tracks = {};
  int _nextSyntheticId = 10000;

  ({
    List<VgDetectedObstacle> confirmed,
    List<VgSuppressedDetection> suppressed,
  }) update(
    List<RawDetectionCandidate> raw, {
    required int nowMs,
    bool lowLight = false,
  }) {
    // 1. Expire stale tracks immediately.
    _tracks.removeWhere((_, t) => nowMs - t.lastSeenMs > staleAfterMs);

    final suppressed = <VgSuppressedDetection>[];

    // 2. Filter tiny noise & suppress duplicate overlapping boxes (NMS).
    final sorted = List<RawDetectionCandidate>.from(raw)
      ..sort((a, b) => b.labelConfidence.compareTo(a.labelConfidence));
    final deduped = <RawDetectionCandidate>[];

    for (final c in sorted) {
      final area = c.normRect.width * c.normRect.height;
      if (area < minAreaRatio) {
        suppressed.add(VgSuppressedDetection(
          label: c.label,
          confidence: c.labelConfidence,
          reason: 'too_small',
        ));
        continue;
      }
      var isDup = false;
      for (final kept in deduped) {
        if (_iou(c.normRect, kept.normRect) > duplicateIouThreshold) {
          isDup = true;
          break;
        }
      }
      if (isDup) {
        suppressed.add(VgSuppressedDetection(
          label: c.label,
          confidence: c.labelConfidence,
          reason: 'duplicate_iou',
        ));
      } else {
        deduped.add(c);
      }
    }

    // 3. Match to existing tracks and update EMA + frame counts.
    final matchedTrackIds = <int>{};
    final confirmed = <VgDetectedObstacle>[];

    for (final c in deduped) {
      _TrackState? track;
      if (c.trackingId != null && _tracks.containsKey(c.trackingId)) {
        track = _tracks[c.trackingId];
      } else {
        var bestIou = matchIouThreshold;
        for (final t in _tracks.values) {
          if (matchedTrackIds.contains(t.trackingId)) continue;
          final score = _iou(c.normRect, t.rect);
          if (score > bestIou) {
            bestIou = score;
            track = t;
          }
        }
      }

      final area = (c.normRect.width * c.normRect.height).clamp(0.0, 1.0);
      if (track == null) {
        final id = c.trackingId ?? _nextSyntheticId++;
        track = _TrackState(
          trackingId: id,
          rect: c.normRect,
          areaRatio: area,
          label: c.label,
          smoothedLabelConf: c.labelConfidence,
          lastSeenMs: nowMs,
        );
        _tracks[id] = track;
      } else {
        track.prevAreaRatio = track.areaRatio;
        track.rect = Rect.fromLTRB(
          _lerp(track.rect.left, c.normRect.left, _emaAlpha),
          _lerp(track.rect.top, c.normRect.top, _emaAlpha),
          _lerp(track.rect.right, c.normRect.right, _emaAlpha),
          _lerp(track.rect.bottom, c.normRect.bottom, _emaAlpha),
        );
        track.areaRatio = _lerp(track.areaRatio, area, _emaAlpha);
        track.confirmedFrames++;
        track.lastSeenMs = nowMs;

        if (track.label.toLowerCase() == c.label.toLowerCase()) {
          track.consistentLabelFrames++;
          track.smoothedLabelConf =
              _lerp(track.smoothedLabelConf, c.labelConfidence, _emaAlpha);
        } else {
          if (c.labelConfidence > track.smoothedLabelConf + 0.12) {
            track.label = c.label;
            track.smoothedLabelConf = c.labelConfidence;
            track.consistentLabelFrames = 1;
          } else {
            track.smoothedLabelConf *= 0.85;
          }
        }
      }
      matchedTrackIds.add(track.trackingId);

      final cx = track.rect.center.dx;
      final zone = cx < 0.34
          ? VgZone.left
          : (cx > 0.66 ? VgZone.right : VgZone.center);

      // Adaptive confirmation: 2 frames for urgent center obstacles, 3 otherwise.
      final urgentCenter = zone == VgZone.center && track.areaRatio >= 0.24;
      final requiredFrames = urgentCenter ? 2 : 3;
      if (track.confirmedFrames < requiredFrames) {
        suppressed.add(VgSuppressedDetection(
          label: track.label,
          confidence: track.smoothedLabelConf,
          reason: 'unconfirmed_frame_${track.confirmedFrames}',
        ));
        continue;
      }

      final existenceConf = ((0.35 + track.confirmedFrames * 0.16) *
              (lowLight ? 0.78 : 1.0))
          .clamp(0.0, 0.96);
      final identityConf = (track.smoothedLabelConf *
              (track.consistentLabelFrames >= 2 ? 1.0 : 0.8))
          .clamp(0.0, 0.98);
      final identityReliable = identityConf >= identityConfidenceThreshold &&
          track.label.isNotEmpty &&
          track.label.toLowerCase() != 'obstacle';

      final approaching = track.prevAreaRatio > 0 &&
          track.areaRatio > track.prevAreaRatio * 1.15 &&
          track.areaRatio > 0.06;

      final proximity = (track.areaRatio >= 0.32 && zone == VgZone.center)
          ? VgProximity.immediateHazard
          : track.areaRatio >= 0.15
              ? VgProximity.nearby
              : approaching
                  ? VgProximity.approaching
                  : VgProximity.distant;

      confirmed.add(VgDetectedObstacle(
        trackingId: track.trackingId,
        label: identityReliable ? track.label : 'Obstacle',
        identityReliable: identityReliable,
        existenceConfidence: existenceConf,
        identityConfidence: identityConf,
        confirmedFrames: track.confirmedFrames,
        normRect: track.rect,
        zone: zone,
        proximity: proximity,
        areaRatio: track.areaRatio,
        approaching: approaching,
      ));
    }

    confirmed.sort((a, b) => b.areaRatio.compareTo(a.areaRatio));
    return (confirmed: confirmed, suppressed: suppressed);
  }

  void reset() {
    _tracks.clear();
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double _iou(Rect a, Rect b) {
    final inter = a.intersect(b);
    if (inter.width <= 0 || inter.height <= 0) return 0;
    final interArea = inter.width * inter.height;
    final unionArea = (a.width * a.height) + (b.width * b.height) - interArea;
    return unionArea <= 0 ? 0 : (interArea / unionArea).clamp(0.0, 1.0);
  }
}
