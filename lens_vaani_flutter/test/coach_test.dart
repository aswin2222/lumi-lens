import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/coach.dart';

Joint from(Joint a, double deg, double len) =>
    Joint(a.x + math.cos(deg * math.pi / 180) * len, a.y + math.sin(deg * math.pi / 180) * len);

Skeleton both(Map<String, Joint> m, {double sure = 1}) => {
      for (final e in m.entries)
        for (final j in J.values.where((j) => j.name.substring(1) == e.key)) j: Joint(e.value.x, e.value.y, sure),
    };

/// Side view of a squat with the knee at [k] degrees.
Skeleton squat(double k, {double lean = 10, double sure = 1, double x = 0}) {
  final ankle = Joint(x, 400), knee = Joint(x, 300);
  final hip = from(knee, 90 + k, 100);
  return both({'Ankle': ankle, 'Knee': knee, 'Hip': hip, 'Shoulder': from(hip, -90 + lean, 120)}, sure: sure);
}

Skeleton pushup(double e, {double sag = 0, bool standing = false}) {
  const shoulder = Joint(100, 100);
  final elbow = Joint(100, 160), hip = standing ? const Joint(100, 220) : Joint(220, 105 + sag);
  return both({
    'Shoulder': shoulder,
    'Elbow': elbow,
    'Wrist': from(elbow, -90 + e, 60),
    'Hip': hip,
    'Knee': standing ? const Joint(100, 320) : const Joint(320, 110),
    'Ankle': standing ? const Joint(100, 420) : const Joint(400, 115),
  });
}

Skeleton curl(double e, {double swing = 0}) {
  const shoulder = Joint(100, 100);
  final elbow = from(shoulder, 90 - swing, 60);
  return both({'Shoulder': shoulder, 'Elbow': elbow, 'Wrist': from(elbow, -90 - swing + e, 55), 'Hip': const Joint(100, 220)});
}

/// Front view. [a] is the arm angle from the body, [w] the feet distance.
Skeleton jack(double a, double w) {
  Joint arm(double x, int dir) =>
      Joint(x + dir * math.sin(a * math.pi / 180) * 110, 100 + math.cos(a * math.pi / 180) * 110);
  return {
    J.lShoulder: const Joint(80, 100),
    J.rShoulder: const Joint(140, 100),
    J.lWrist: arm(80, -1),
    J.rWrist: arm(140, 1),
    J.lHip: const Joint(90, 220),
    J.rHip: const Joint(130, 220),
    J.lAnkle: Joint(110 - w / 2, 420),
    J.rAnkle: Joint(110 + w / 2, 420),
  };
}

/// Side view of a lunge, feet apart, with both knees at [k].
Skeleton lunge(double k) {
  const hip = Joint(200, 250);
  final bend = 180 - k;
  final front = from(hip, 90 - bend * .7, 100), back = from(hip, 90 + bend * .2 + 20, 100);
  return {
    for (final s in [J.lShoulder, J.rShoulder]) s: const Joint(202, 130),
    J.lHip: hip,
    J.rHip: hip,
    J.lKnee: front,
    J.rKnee: back,
    J.lAnkle: from(front, 90 + bend * .3, 100),
    J.rAnkle: from(back, 90 + 20 + bend * .95, 100),
  };
}

Skeleton situp(double up) {
  const hip = Joint(200, 400);
  return both({
    'Hip': hip,
    'Shoulder': from(hip, 180 + up, 120),
    'Knee': const Joint(270, 330),
    'Ankle': const Joint(320, 400),
  });
}

class Film {
  Film(Exercise e) : judge = Judge(e);
  final Judge judge;
  int ms = 0;
  final cues = <Cue>[];

  void hold(Skeleton? s, int forMs) {
    for (var t = 0; t < forMs; t += 66) {
      final c = judge.add(s, ms += 66);
      if (c != null) cues.add(c);
    }
  }

  /// Goes from [a] to [b] and back, with a short rest.
  void rep(Skeleton Function(double) body, double a, double b, {int steps = 12}) {
    hold(body(a), 400);
    for (var i = 0; i <= steps; i++) {
      hold(body(a + (b - a) * i / steps), 66);
    }
    hold(body(b), 260);
    for (var i = steps; i >= 0; i--) {
      hold(body(a + (b - a) * i / steps), 66);
    }
    hold(body(a), 400);
  }
}

void main() {
  test('angles', () {
    expect(angle(const Joint(0, -1), const Joint(0, 0), const Joint(0, 1)), closeTo(180, .01));
    expect(angle(const Joint(1, 0), const Joint(0, 0), const Joint(0, 1)), closeTo(90, .01));
    final s = squat(90);
    expect(angle(s[J.lHip]!, s[J.lKnee]!, s[J.lAnkle]!), closeTo(90, .01));
  });

  final good = <Exercise, void Function(Film)>{
    Exercise.squat: (f) => f.rep(squat, 176, 85),
    Exercise.pushup: (f) => f.rep(pushup, 172, 80),
    Exercise.curl: (f) => f.rep(curl, 165, 45),
    Exercise.jack: (f) => f.rep((v) => jack(15 + v * 150, 30 + v * 130), 0, 1, steps: 6),
    Exercise.lunge: (f) => f.rep(lunge, 178, 92),
    Exercise.situp: (f) => f.rep(situp, 3, 75),
  };
  for (final e in good.entries) {
    test('counts five good ${e.key.name}s, once each', () {
      final f = Film(e.key);
      for (var i = 0; i < 5; i++) {
        e.value(f);
      }
      expect((f.judge.valid, f.judge.invalid), (5, 0));
      expect(f.judge.form, greaterThan(80));
    });
    test('half a ${e.key.name} is not a point', () {
      final f = Film(e.key);
      final half = <Exercise, void Function()>{
        Exercise.squat: () => f.rep(squat, 176, 122),
        Exercise.pushup: () => f.rep(pushup, 172, 118),
        Exercise.curl: () => f.rep(curl, 165, 92),
        Exercise.jack: () => f.rep((v) => jack(15 + v * 85, 30 + v * 75), 0, 1),
        Exercise.lunge: () => f.rep(lunge, 178, 128),
        Exercise.situp: () => f.rep(situp, 3, 46),
      };
      half[e.key]!();
      expect((f.judge.valid, f.judge.invalid), (0, 1));
      expect(f.cues.last, Cue.incomplete);
    });
    test('standing or resting still never counts a ${e.key.name}', () {
      final f = Film(e.key);
      for (final s in [squat(176), pushup(172), curl(165), jack(15, 30), situp(3)]) {
        f.hold(s, 1500);
      }
      expect(f.judge.valid, 0);
    });
  }

  test('wrong form is refused and says what to fix', () {
    final a = Film(Exercise.squat)..rep((k) => squat(k, lean: 70), 176, 85);
    expect((a.judge.valid, a.judge.invalid, a.cues.last), (0, 1, Cue.chestUp));
    final b = Film(Exercise.pushup)..rep((k) => pushup(k, sag: 60), 172, 80);
    expect((b.judge.valid, b.cues.last), (0, Cue.bodyStraight));
    final c = Film(Exercise.curl)..rep((k) => curl(k, swing: 70), 165, 45);
    expect((c.judge.valid, c.cues.last), (0, Cue.elbowStill));
  });

  test('walking is not a squat', () {
    final f = Film(Exercise.squat);
    for (var i = 0; i < 80; i++) {
      // One knee bends while the other is straight, and the body moves along.
      final s = squat(175, x: i * 12.0), swing = squat(120 + 50 * math.cos(i / 3).abs(), x: i * 12.0);
      f.hold({...s, J.lKnee: swing[J.lKnee]!, J.lHip: swing[J.lHip]!, J.lAnkle: swing[J.lAnkle]!}, 66);
    }
    expect((f.judge.valid, f.judge.invalid), (0, 0));
  });

  test('bending the arms while standing is not a push-up', () {
    final f = Film(Exercise.pushup)..rep((k) => pushup(k, standing: true), 172, 80);
    expect((f.judge.valid, f.judge.invalid), (0, 0));
  });

  test('only raising the arms is not a jumping jack', () {
    final f = Film(Exercise.jack)..rep((v) => jack(15 + v * 150, 30), 0, 1);
    expect(f.judge.valid, 0);
  });

  test('a squat with feet together is not a lunge', () {
    final f = Film(Exercise.lunge)..rep(squat, 176, 85);
    expect(f.judge.valid, 0);
  });

  test('starting at the bottom does not count until the start position is seen', () {
    final f = Film(Exercise.squat)..hold(squat(85), 800);
    for (var k = 85.0; k < 176; k += 9) {
      f.hold(squat(k), 66);
    }
    expect(f.judge.valid, 0);
    f.rep(squat, 176, 85);
    expect(f.judge.valid, 1);
  });

  test('losing the body stops the count, says so once, and starts again', () {
    final f = Film(Exercise.squat)
      ..hold(squat(176), 500)
      ..hold(squat(85), 300)
      ..hold(squat(85, sure: .2), 3000);
    expect(f.judge.tracking, isFalse);
    f.hold(squat(176), 600);
    expect(f.judge.valid, 0);
    expect(f.cues, [Cue.start, Cue.lost, Cue.start]);
  });

  test('a short gap in the picture does not lose the repetition', () {
    final f = Film(Exercise.squat)
      ..hold(squat(176), 500)
      ..hold(squat(85), 400)
      ..hold(null, 300)
      ..hold(squat(85), 200)
      ..hold(squat(176), 500);
    expect(f.judge.valid, 1);
  });

  test('plank counts seconds held well, and stops when the hips drop', () {
    final f = Film(Exercise.plank)..hold(pushup(172), 5300);
    expect(f.judge.valid, 5);
    f.hold(pushup(172, sag: 70), 3000);
    expect((f.judge.valid, f.judge.invalid), (5, 1));
    f.hold(pushup(172, standing: true), 3000);
    expect((f.judge.valid, f.judge.invalid), (5, 1));
  });
}
