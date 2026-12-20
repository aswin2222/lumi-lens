import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/visionguard/ambient_light_service.dart';
import 'package:lens_vaani/visionguard/hazard_assessment_service.dart';
import 'package:lens_vaani/visionguard/surface_hazard_detection_service.dart';
import 'package:lens_vaani/visionguard/temporal_verification_engine.dart';
import 'package:lens_vaani/visionguard/visionguard_controller.dart';
import 'package:lens_vaani/visionguard/visionguard_messages.dart';
import 'package:lens_vaani/visionguard/visionguard_models.dart';
import 'package:lens_vaani/visionguard/visionguard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AmbientLightService detects sustained darkness with hysteresis and camera block', () {
    final light = AmbientLightService();
    final covered = Uint8List(64 * 48)..fillRange(0, 64 * 48, 2);
    for (var i = 0; i < 4; i++) {
      final r = light.analyzeYPlane(covered, 64, 48, 64);
      final s = light.update(r, torchCurrentlyOn: false);
      if (i == 3) expect(s.cameraBlocked, isTrue);
    }

    light.reset();
    final darkTextured = Uint8List.fromList([
      for (var i = 0; i < 64 * 48; i++) (i.isEven ? 10 : 34),
    ]);
    for (var i = 0; i < 4; i++) {
      final r = light.analyzeYPlane(darkTextured, 64, 48, 64);
      final s = light.update(r, torchCurrentlyOn: false);
      if (i == 3) {
        expect(s.cameraBlocked, isFalse);
        expect(s.torchRecommended, isTrue);
      }
    }
  });

  test('SurfaceHazardDetectionService disables unvalidated pothole heuristics', () {
    final surface = SurfaceHazardDetectionService();
    expect(surface.hasTrainedHazardModel, isFalse);
    expect(surface.evaluate(isLowLight: false), isEmpty);
    final low = surface.evaluate(isLowLight: true);
    expect(low.length, 1);
    expect(low.first.kind, VgSurfaceHazardKind.limitedGroundVisibility);
  });

  test('TemporalVerificationEngine suppresses single-frame noise, duplicates, and uncertain labels', () {
    final engine = TemporalVerificationEngine();
    const sideBox = Rect.fromLTRB(0.05, 0.25, 0.25, 0.70); // area = 0.09
    const dupBox = Rect.fromLTRB(0.06, 0.26, 0.26, 0.70);

    // Frame 1: single frame + duplicate -> both suppressed
    final r1 = engine.update(
      const [
        RawDetectionCandidate(normRect: sideBox, label: 'Chair', labelConfidence: 0.45, trackingId: 1),
        RawDetectionCandidate(normRect: dupBox, label: 'Chair', labelConfidence: 0.40, trackingId: 2),
      ],
      nowMs: 1000,
    );
    expect(r1.confirmed, isEmpty);
    expect(r1.suppressed.any((s) => s.reason == 'duplicate_iou'), isTrue);
    expect(r1.suppressed.any((s) => s.reason == 'unconfirmed_frame_1'), isTrue);

    // Frame 2: still unconfirmed for non-urgent side obstacle
    final r2 = engine.update(
      const [
        RawDetectionCandidate(normRect: sideBox, label: 'Chair', labelConfidence: 0.45, trackingId: 1),
      ],
      nowMs: 1200,
    );
    expect(r2.confirmed, isEmpty);

    // Frame 3: confirmed existence, but uncertain identity (<0.60) -> generic 'Obstacle'
    final r3 = engine.update(
      const [
        RawDetectionCandidate(normRect: sideBox, label: 'Chair', labelConfidence: 0.45, trackingId: 1),
      ],
      nowMs: 1400,
    );
    expect(r3.confirmed.length, 1);
    expect(r3.confirmed.first.identityReliable, isFalse);
    expect(r3.confirmed.first.label, 'Obstacle');

    // Stale expiry after > 900 ms
    final r4 = engine.update(const [], nowMs: 2500);
    expect(r4.confirmed, isEmpty);
  });

  test('HazardAssessmentService suppresses distant objects and classifies risk accurately', () {
    const assessor = HazardAssessmentService();

    // Distant stationary object should NOT trigger alerts
    final distantOnly = assessor.assess(
      obstacles: const [
        VgDetectedObstacle(
          trackingId: 10,
          label: 'Person',
          identityReliable: true,
          existenceConfidence: 0.85,
          identityConfidence: 0.80,
          confirmedFrames: 4,
          normRect: Rect.fromLTRB(0.05, 0.2, 0.20, 0.4),
          zone: VgZone.left,
          proximity: VgProximity.distant,
          areaRatio: 0.03,
        ),
      ],
      surfaceHazards: const [],
      cameraBlocked: false,
      unsuitableOrientation: false,
      visibilityLimited: false,
    );
    expect(distantOnly, isEmpty);

    // Immediate center obstacle -> critical immediatePotentialHazard
    final immediate = assessor.assess(
      obstacles: const [
        VgDetectedObstacle(
          trackingId: 11,
          label: 'Wall',
          identityReliable: true,
          existenceConfidence: 0.90,
          identityConfidence: 0.85,
          confirmedFrames: 3,
          normRect: Rect.fromLTRB(0.25, 0.15, 0.75, 0.85),
          zone: VgZone.center,
          proximity: VgProximity.immediateHazard,
          areaRatio: 0.35,
        ),
      ],
      surfaceHazards: const [],
      cameraBlocked: false,
      unsuitableOrientation: false,
      visibilityLimited: false,
    );
    expect(immediate.first.riskLevel, VgRiskLevel.immediatePotentialHazard);
    expect(immediate.first.messageKey, 'immediateHazard');
  });

  test('VisionGuardMessages uses blind-accessible non-visual language in all 6 languages', () {
    const keys = [
      'started',
      'paused',
      'stopped',
      'unavailable',
      'cameraBlocked',
      'lowLightTorchOn',
      'visibilityLimited',
      'unsuitableOrientation',
      'immediateHazard',
      'obstacleLeft',
      'obstacleCenter',
      'obstacleRight',
      'approachingLeft',
      'approachingRight',
      'bothSidesBlocked',
      'leftMoreOpen',
      'rightMoreOpen',
      'groundLimited',
    ];
    for (final k in keys) {
      final en = VisionGuardMessages.get(k, VgLang.en).toLowerCase();
      expect(en, isNot(contains('look')));
      expect(en, isNot(contains('see')));
      expect(en, isNot(contains('watch')));
      expect(en, isNot(contains('visually')));
      expect(en, isNot(contains('road is clear')));
      for (final lang in VgLang.values) {
        expect(VisionGuardMessages.get(k, lang), isNotEmpty);
      }
    }
  });

  testWidgets('VisionGuardScreen renders accessible controls and safety notice', (t) async {
    final ctrl = VisionGuardController();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VisionGuardScreen(controller: ctrl)),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));

    expect(find.text('VisionGuard'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    await t.tap(find.byIcon(Icons.tune_rounded));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.scrollUntilVisible(find.text('Help and safety'), 300, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.text('Help and safety'));
    await t.pump();
    await t.tap(find.text('Help and safety'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('cane'), findsWidgets);
  });
}
