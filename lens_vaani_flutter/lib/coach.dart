import 'dart:math' as math;

/// A body point in picture coordinates. [sure] is 0 to 1.
class Joint {
  const Joint(this.x, this.y, [this.sure = 1]);
  final double x, y, sure;
}

enum J { nose, lShoulder, rShoulder, lElbow, rElbow, lWrist, rWrist, lHip, rHip, lKnee, rKnee, lAnkle, rAnkle }

typedef Skeleton = Map<J, Joint>;

enum Exercise {
  squat,
  pushup,
  curl,
  jack,
  lunge,
  situp,
  plank;

  /// A plank is held: its count is seconds, not repetitions.
  bool get isHold => this == plank;

  /// Jumping jacks are judged from the front, everything else from the side.
  bool get fromFront => this == jack;
}

/// What the coach can say. The words are in words.dart.
enum Cue { lost, start, good, great, incomplete, chestUp, bodyStraight, elbowStill, armsAndLegs, moved }

/// One finished attempt. Only [ok] ones are points.
class Attempt {
  const Attempt({required this.ok, required this.form, required this.cue});
  final bool ok;

  /// 0 to 100. An estimate from the camera, not a medical measurement.
  final int form;
  final Cue cue;
}

/// The angle at [b], in degrees: 180 is straight.
double angle(Joint a, Joint b, Joint c) {
  final one = math.atan2(a.y - b.y, a.x - b.x), two = math.atan2(c.y - b.y, c.x - b.x);
  final d = ((one - two) * 180 / math.pi).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// What one picture says about the exercise: how far the movement is (0 is the
/// start position, 1 is the full range), and how far the body is from good form.
class _Look {
  const _Look(this.depth, {this.wrong = 0, this.why = Cue.incomplete, this.pose = true, this.anchor});
  final double depth, wrong;
  final Cue why;

  /// Whether the body is in the right position for this exercise at all.
  final bool pose;

  /// A point that stays in place during the exercise, as x in body lengths.
  final double? anchor;
}

/// Counts repetitions from body joints. Plain Dart with no camera, so it can be
/// tested with numbers.
///
/// A repetition counts only when it goes: start position held, movement, enough
/// range, good alignment, back to the start position. Walking, waving, standing
/// and half movements do not count. While the joints cannot be seen, it waits.
class Judge {
  Judge(this.exercise);
  final Exercise exercise;

  int valid = 0, invalid = 0, lastForm = 0;
  double _forms = 0;

  /// The average form of everything that was judged.
  int get form => valid + invalid == 0 ? 0 : (_forms / (valid + invalid)).round();

  /// 0 (start position) to 1 (full range) right now.
  double depth = 0;

  /// Whether the body can be seen well enough to count.
  bool tracking = false;

  // How much of the full range is needed. The rest is room for real bodies.
  static const _enough = .8, _begin = .32, _home = .18;

  bool _armed = false, _moving = false;
  int _homeSince = -1, _movingSince = 0, _lastSeen = -1, _lastMs = -1;
  double _peak = 0, _worst = 0;
  Cue _worstWhy = Cue.incomplete;
  double? _anchor;
  double _drift = 0;
  int _wrongPose = 0;

  // Plank only.
  int _held = 0, _bad = 0;
  double _heldWrong = 0;
  bool _heldAny = false;

  /// Whether the person holds the start position now.
  bool get inPlace => tracking && (exercise.isHold ? depth > 0 : _armed || _moving);

  /// Starts counting from zero. The person may already be in position.
  void restart() {
    valid = invalid = lastForm = 0;
    _forms = 0;
    _moving = false;
    _held = _bad = 0;
    _heldAny = false;
  }

  /// What the last picture led to, when there is something to say or count.
  Attempt? attempt;

  /// Feeds one picture, [ms] being any steadily rising clock. Returns something
  /// to say, or null. [attempt] is set when a try was counted or refused.
  Cue? add(Skeleton? body, int ms) {
    attempt = null;
    final step = _lastMs < 0 ? 0 : (ms - _lastMs).clamp(0, 400);
    _lastMs = ms;
    final look = body == null ? null : _look(body);
    if (look == null) {
      // A short gap is normal. After a longer one the try is dropped.
      if (_lastSeen < 0) _lastSeen = ms;
      if (ms - _lastSeen < 900) return null;
      final was = tracking;
      tracking = false;
      _forget();
      return was ? Cue.lost : null;
    }
    _lastSeen = ms;
    Cue? say;
    if (!tracking) {
      tracking = true;
      say = Cue.start;
    }
    return (exercise.isHold ? _hold(look, step) : _rep(look, ms)) ?? say;
  }

  void _forget() {
    _armed = _moving = false;
    _homeSince = -1;
    depth = 0;
    _held = _bad = 0;
  }

  Cue? _rep(_Look l, int ms) {
    depth += (l.depth - depth) * .6;
    if (!l.pose) {
      // Out of position for a few pictures in a row: not this exercise.
      if (++_wrongPose > 4) _forget();
      return null;
    }
    _wrongPose = 0;
    if (!_moving) {
      if (depth < _home) {
        if (_homeSince < 0) _homeSince = ms;
        if (ms - _homeSince >= 200) _armed = true;
        _anchor = l.anchor;
      } else if (depth > _begin && _armed) {
        _moving = true;
        _movingSince = ms;
        _peak = _worst = _drift = 0;
      } else {
        _homeSince = -1;
      }
    }
    if (!_moving) return null;
    _peak = math.max(_peak, depth);
    if (l.wrong > _worst) {
      _worst = l.wrong;
      _worstWhy = l.why;
    }
    if (_anchor != null && l.anchor != null) _drift = math.max(_drift, (l.anchor! - _anchor!).abs());
    final took = ms - _movingSince;
    if (took > 12000) {
      _forget();
      return null;
    }
    if (depth >= _home) return null;

    // Back at the start: decide.
    _moving = _armed = false;
    _homeSince = ms;
    _armed = true;
    if (_peak < .5) return null; // a small sway, not a try
    final short = math.max(0.0, 1 - _peak / .97);
    final form = (100 - short * 90 - _worst * 1.6).clamp(10, 100).round();
    final Cue cue;
    var ok = false;
    if (_drift > .45 || took < 300) {
      cue = Cue.moved;
    } else if (_peak < _enough) {
      cue = Cue.incomplete;
    } else if (_worst > 15) {
      cue = _worstWhy;
    } else {
      ok = true;
      cue = form >= 90 ? Cue.great : Cue.good;
    }
    return _done(Attempt(ok: ok, form: form, cue: cue));
  }

  /// Every full second in a good plank counts once.
  Cue? _hold(_Look l, int step) {
    depth = l.pose ? (1 - l.wrong / 30).clamp(0, 1) : 0;
    if (l.pose && l.wrong <= 15) {
      _bad = 0;
      _held += step;
      _heldWrong += (l.wrong - _heldWrong) * .2;
      if (_held < 1000) return null;
      _held -= 1000;
      _heldAny = true;
      _done(Attempt(ok: true, form: (100 - _heldWrong * 1.6).clamp(10, 100).round(), cue: Cue.good));
      // Speaks every ten seconds, not every second.
      return valid % 10 == 0 ? Cue.good : null;
    }
    _bad += step;
    if (_bad < 700) return null;
    _held = 0;
    if (!_heldAny) return null;
    _heldAny = false;
    return _done(Attempt(ok: false, form: 40, cue: Cue.bodyStraight));
  }

  Cue _done(Attempt a) {
    attempt = a;
    a.ok ? valid++ : invalid++;
    lastForm = a.form;
    _forms += a.form;
    return a.cue;
  }

  // ---- What each exercise looks like ----

  _Look? _look(Skeleton s) => switch (exercise) {
        Exercise.squat => _squat(s),
        Exercise.pushup => _pushup(s),
        Exercise.curl => _curl(s),
        Exercise.jack => _jack(s),
        Exercise.lunge => _lunge(s),
        Exercise.situp => _situp(s),
        Exercise.plank => _plank(s),
      };

  static const _left = [J.lShoulder, J.lElbow, J.lWrist, J.lHip, J.lKnee, J.lAnkle];
  static const _right = [J.rShoulder, J.rElbow, J.rWrist, J.rHip, J.rKnee, J.rAnkle];

  /// The better seen side, or null when a needed joint is not sure on either.
  static List<Joint>? _side(Skeleton s, List<int> need) {
    List<Joint>? best;
    var bestSure = 0.0;
    for (final side in const [_left, _right]) {
      final j = [for (final i in need) s[side[i]]];
      if (j.any((x) => x == null || x.sure < .5)) continue;
      final sure = j.fold(0.0, (a, x) => a + x!.sure);
      if (sure > bestSure) {
        bestSure = sure;
        best = j.cast<Joint>();
      }
    }
    return best;
  }

  static double _dist(Joint a, Joint b) => math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));

  /// Degrees between the body and straight up.
  static double _lean(Joint shoulder, Joint hip) =>
      math.atan2((shoulder.x - hip.x).abs(), hip.y - shoulder.y) * 180 / math.pi;

  static double _part(double v, double from, double to) => ((v - from) / (to - from)).clamp(0.0, 1.0);

  static double? _knee(Skeleton s, List<J> side) {
    final h = s[side[3]], k = s[side[4]], a = s[side[5]];
    if (h == null || k == null || a == null || h.sure < .5 || k.sure < .5 || a.sure < .5) return null;
    return angle(h, k, a);
  }

  _Look? _squat(Skeleton s) {
    final b = _side(s, const [0, 3, 4, 5]);
    if (b == null) return null;
    final [shoulder, hip, knee, ankle] = b;
    final l = _knee(s, _left), r = _knee(s, _right);
    // Both knees must bend: this is what keeps steps and lifted knees out.
    final bend = l != null && r != null ? math.max(l, r) : angle(hip, knee, ankle);
    final leg = _dist(hip, knee) + _dist(knee, ankle);
    final lean = _lean(shoulder, hip);
    return _Look(
      _part(bend, 165, 95),
      wrong: math.max(0, lean - 45),
      why: Cue.chestUp,
      pose: lean < 80 && ankle.y > knee.y,
      anchor: ankle.x / math.max(1, leg),
    );
  }

  _Look? _lunge(Skeleton s) {
    final b = _side(s, const [0, 3, 4, 5]);
    final l = _knee(s, _left), r = _knee(s, _right);
    if (b == null || l == null || r == null) return null;
    final [shoulder, hip, knee, ankle] = b;
    final leg = _dist(hip, knee) + _dist(knee, ankle);
    final apart = (s[J.lAnkle]!.x - s[J.rAnkle]!.x).abs() / math.max(1, leg);
    final front = _part(math.min(l, r), 165, 100), back = _part(math.max(l, r), 168, 125);
    final lean = _lean(shoulder, hip);
    return _Look(
      // Feet together with bent knees is a squat, not a lunge.
      math.min(front, back) * (apart > .45 ? 1 : .3),
      wrong: math.max(0, lean - 28),
      why: Cue.chestUp,
      pose: lean < 70,
    );
  }

  static bool _lying(Joint shoulder, Joint other) =>
      (shoulder.y - other.y).abs() < (shoulder.x - other.x).abs() * .9;

  _Look? _pushup(Skeleton s) {
    final b = _side(s, const [0, 1, 2, 3, 4]);
    if (b == null) return null;
    final [shoulder, elbow, wrist, hip, knee] = b;
    final torso = math.max(1.0, _dist(shoulder, hip));
    return _Look(
      _part(angle(shoulder, elbow, wrist), 158, 92),
      wrong: math.max(0, 162 - angle(shoulder, hip, knee)),
      why: Cue.bodyStraight,
      // Lying, and held up by the hands: waving an arm does not count.
      pose: _lying(shoulder, hip) && wrist.y > shoulder.y,
      anchor: wrist.x / torso,
    );
  }

  _Look? _plank(Skeleton s) {
    final b = _side(s, const [0, 1, 3, 5]);
    if (b == null) return null;
    final [shoulder, elbow, hip, ankle] = b;
    final torso = math.max(1.0, _dist(shoulder, hip));
    return _Look(
      1,
      wrong: math.max(0, 165 - angle(shoulder, hip, ankle)),
      why: Cue.bodyStraight,
      // Resting flat on the floor is not a plank: the elbow is below the shoulder.
      pose: _lying(shoulder, ankle) && elbow.y - shoulder.y > torso * .25,
    );
  }

  _Look? _curl(Skeleton s) {
    _Look? best;
    for (final side in const [_left, _right]) {
      final j = [for (final i in const [0, 1, 2, 3]) s[side[i]]];
      if (j.any((x) => x == null || x.sure < .5)) continue;
      final [shoulder, elbow, wrist, hip] = j.cast<Joint>();
      final torso = math.max(1.0, _dist(shoulder, hip));
      final look = _Look(
        _part(angle(shoulder, elbow, wrist), 150, 60),
        // The elbow stays beside the body. Swinging it up is cheating.
        wrong: math.max(0, angle(elbow, shoulder, hip) - 35),
        why: Cue.elbowStill,
        pose: _lean(shoulder, hip) < 40,
        anchor: hip.x / torso,
      );
      // The arm that does the work.
      if (best == null || look.depth > best.depth) best = look;
    }
    return best;
  }

  _Look? _jack(Skeleton s) {
    final need = [
      for (final k in const [J.lShoulder, J.rShoulder, J.lWrist, J.rWrist, J.lHip, J.rHip, J.lAnkle, J.rAnkle]) s[k]
    ];
    if (need.any((x) => x == null || x.sure < .5)) return null;
    final [ls, rs, lw, rw, lh, rh, la, ra] = need.cast<Joint>();
    final torso = math.max(1.0, (_dist(ls, lh) + _dist(rs, rh)) / 2);
    final arms = math.min(_part(angle(lh, ls, lw), 45, 135), _part(angle(rh, rs, rw), 45, 135));
    final legs = _part((la.x - ra.x).abs() / torso, .55, 1.05);
    final lower = math.min(arms, legs), higher = math.max(arms, legs);
    return _Look(
      // Closed needs both closed. Only arms, or only legs, is half a jack.
      lower < .25 && higher > .5 ? .6 : (lower + higher) / 2,
      wrong: higher > .9 && lower < .3 ? 20 : 0,
      why: Cue.armsAndLegs,
      pose: ls.y < lh.y && lh.y < la.y,
      anchor: (lh.x + rh.x) / 2 / torso,
    );
  }

  _Look? _situp(Skeleton s) {
    final b = _side(s, const [0, 3, 4]);
    if (b == null) return null;
    final [shoulder, hip, knee] = b;
    final torso = math.max(1.0, _dist(shoulder, hip));
    final up = math.atan2(hip.y - shoulder.y, (hip.x - shoulder.x).abs()) * 180 / math.pi;
    final ankles = [s[J.lAnkle], s[J.rAnkle]].nonNulls.where((a) => a.sure >= .5);
    return _Look(
      _part(up, 18, 62),
      // On the floor: the hips are about as low as the feet, with knees bent up.
      pose: knee.y < hip.y + torso * .25 && ankles.every((a) => (a.y - hip.y).abs() < torso * .6),
      anchor: hip.x / torso,
    );
  }
}
