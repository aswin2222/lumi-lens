import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/coach.dart';

/// A side view of someone squatting until the knee is at [knee] degrees.
Body squat(double knee, {double lean = 10, double sure = 1}) {
  const ankle = Joint(0, 0);
  final bend = (180 - knee) * math.pi / 180, l = lean * math.pi / 180;
  final hip = Joint(-math.sin(bend) * 100, -100 - math.cos(bend) * 100);
  return Body(
    shoulder: Joint(hip.x + math.sin(l) * 120, hip.y - math.cos(l) * 120, sure),
    hip: hip,
    knee: const Joint(0, -100),
    ankle: ankle,
  );
}

Body pushup(double elbow) {
  final e = elbow * math.pi / 180;
  return Body(
    shoulder: const Joint(0, 0),
    hip: const Joint(120, 5),
    knee: const Joint(220, 10),
    ankle: const Joint(300, 14),
    elbow: const Joint(0, 60),
    wrist: Joint(math.sin(e) * 60, 60 - math.cos(e) * 60),
  );
}

Cue? rep(RepCounter c, Body Function(double) body, double low) {
  Cue? last;
  for (final a in [for (var a = 175.0; a > low; a -= 8) a, low, low, low, low, low, for (var a = low; a < 176; a += 8) a, 176.0, 176.0, 176.0]) {
    last = c.add(body(a)) ?? last;
  }
  return last;
}

void main() {
  test('angles', () {
    expect(angle(const Joint(0, -1), const Joint(0, 0), const Joint(0, 1)), closeTo(180, .01));
    expect(angle(const Joint(1, 0), const Joint(0, 0), const Joint(0, 1)), closeTo(90, .01));
    expect(angle(squat(90).hip, squat(90).knee, squat(90).ankle), closeTo(90, .01));
  });

  test('counts five deep squats and praises them', () {
    final c = RepCounter(Exercise.squat);
    for (var i = 0; i < 5; i++) {
      expect(rep(c, squat, 85), Cue.great);
    }
    expect(c.reps, 5);
    expect(c.score, greaterThan(90));
  });

  test('a shallow squat counts, with advice to go lower', () {
    final c = RepCounter(Exercise.squat);
    expect(rep(c, squat, 112), Cue.lower);
    expect(c.reps, 1);
    expect(c.lastScore, lessThan(85));
  });

  test('leaning far forward gets a chest-up cue', () {
    expect(rep(RepCounter(Exercise.squat), (a) => squat(a, lean: 65), 85), Cue.chestUp);
  });

  test('standing, small bends and an unsure picture do not count', () {
    final c = RepCounter(Exercise.squat);
    rep(c, squat, 140);
    rep(c, (a) => squat(a, sure: .2), 85);
    expect(c.reps, 0);
  });

  test('asks to get in view once', () {
    final c = RepCounter(Exercise.squat);
    final cues = [for (var i = 0; i < 60; i++) c.add(null)].nonNulls;
    expect(cues, [Cue.getInView]);
    expect(c.add(squat(175)), Cue.start);
  });

  test('counts push-ups, but not arm bends while standing', () {
    final c = RepCounter(Exercise.pushup);
    rep(c, pushup, 85);
    expect(c.reps, 1);
    Body standing(double a) {
      final b = pushup(a);
      return Body(shoulder: b.shoulder, hip: const Joint(0, 120), knee: const Joint(0, 220), ankle: const Joint(0, 300), elbow: b.elbow, wrist: b.wrist);
    }

    rep(c, standing, 85);
    expect(c.reps, 1);
  });
}
